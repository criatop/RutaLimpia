package com.rutalimpia.solicitudes.messaging;

import com.fasterxml.jackson.databind.ObjectMapper;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.Map;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;
import software.amazon.awssdk.services.sqs.SqsClient;
import software.amazon.awssdk.services.sqs.model.SendMessageRequest;

@Component
@ConditionalOnProperty(name = "rutalimpia.publisher.mode", havingValue = "sqs")
public class SqsAsignacionPublisher implements AsignacionPublisher {

    private final SqsClient sqsClient;
    private final String queueUrl;
    private final ObjectMapper objectMapper = new ObjectMapper();

    public SqsAsignacionPublisher(SqsClient sqsClient,
            @Value("${rutalimpia.sqs.queue-url:}") String queueUrl) {
        this.sqsClient = sqsClient;
        this.queueUrl = queueUrl;
    }

    @Override
    public void publicar(String folio) {
        Map<String, String> payload = new LinkedHashMap<>();
        payload.put("solicitudId", folio);
        payload.put("estado", "PENDIENTE");
        payload.put("timestamp", Instant.now().toString());
        try {
            sqsClient.sendMessage(SendMessageRequest.builder()
                    .queueUrl(queueUrl)
                    .messageBody(objectMapper.writeValueAsString(payload))
                    .build());
        } catch (Exception e) {
            throw new IllegalStateException("No se pudo publicar en SQS la solicitud " + folio, e);
        }
    }
}

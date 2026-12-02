package com.rutalimpia.solicitudes.messaging;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.lang.reflect.Proxy;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.Test;
import software.amazon.awssdk.services.sqs.SqsClient;
import software.amazon.awssdk.services.sqs.model.SendMessageRequest;
import software.amazon.awssdk.services.sqs.model.SendMessageResponse;

class SqsAsignacionPublisherTest {

    @Test
    void publicar_enviaPayloadConContratoAcordado() throws Exception {
        List<SendMessageRequest> capturados = new ArrayList<>();
        SqsClient client = (SqsClient) Proxy.newProxyInstance(
                SqsClient.class.getClassLoader(),
                new Class<?>[] {SqsClient.class},
                (proxy, method, args) -> {
                    if ("sendMessage".equals(method.getName())
                            && args != null
                            && args.length > 0
                            && args[0] instanceof SendMessageRequest) {
                        capturados.add((SendMessageRequest) args[0]);
                        return SendMessageResponse.builder().build();
                    }
                    if ("serviceName".equals(method.getName())) {
                        return "sqs";
                    }
                    if (method.getReturnType() == boolean.class) {
                        return false;
                    }
                    return null;
                });

        new SqsAsignacionPublisher(client, "http://cola").publicar("F-123");

        assertEquals(1, capturados.size());
        SendMessageRequest request = capturados.get(0);
        assertEquals("http://cola", request.queueUrl());
        JsonNode payload = new ObjectMapper().readTree(request.messageBody());
        assertEquals("F-123", payload.get("solicitudId").asText());
        assertEquals("PENDIENTE", payload.get("estado").asText());
        assertDoesNotThrow(() -> Instant.parse(payload.get("timestamp").asText()));
        assertTrue(payload.has("timestamp"));
    }

    @Test
    void modoLocal_noDependeDeSqs() {
        LocalAsignacionPublisher local = new LocalAsignacionPublisher();
        assertDoesNotThrow(() -> local.publicar("F-999"));
    }
}

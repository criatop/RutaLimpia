# Estrategia de ramas

- `main`: rama estable. Solo recibe merges desde `develop`.
- `develop`: rama de integración. Nace de `main`.
- `feature/*`: desarrollos nuevos. Nacen de `develop` y se integran de vuelta con Pull Request a `develop`.
- `hotfix/*`: correcciones urgentes sobre `main`; después se fusionan también en `develop`.

Reglas:

- No se hace push directo a `main`.
- Toda feature se integra mediante PR a `develop`, y `develop` se integra a `main` cuando la versión esté lista.

Estado actual: existen `main`, `develop`, `feature/*` y `hotfix/*`. El trabajo normal va por PR a `develop`, y `develop` se integra a `main`.

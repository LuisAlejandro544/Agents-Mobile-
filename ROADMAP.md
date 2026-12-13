# Roadmap de Kinetik Agent

Plan evolutivo por fases para convertir **Kinetik Agent** en un agente móvil completo comparable a los agentes de escritorio.

## Fase 1 — Núcleo Streaming y Bóveda Segura (Completada)
- [x] Motor nativo en Rust `1.100.1` con Tokio, Reqwest `0.13`, `rustls + ring + webpki-roots` y parser SSE.
- [x] Soporte de protocolos *OpenAI-compatible*, *Gemini `streamGenerateContent`* y *Mensajes v1*.
- [x] Cancelación instantánea de streams activos mediante registro `watch` en Rust.
- [x] Prueba de conectividad y latencia TLS desde Rust (`test_provider_connection`).
- [x] App Flutter con 4 pantallas (`Agente`, `Sesiones`, `Bóveda API`, `Ajustes`), Markdown y modos Claro/Oscuro.
- [x] Cifrado local de API Keys con `flutter_secure_storage` v10 (`minSdk 23`).
- [x] Pipeline de GitHub Actions con caché y Gradle `9.9.4` generando APKs Debug de 32 y 64 bits.

## Fase 2 — Capacidades Agénticas y Herramientas Locales
- [ ] Bucle autónomo de herramientas (*Tool Calling*) coordinado desde Rust con confirmación visual del usuario en Flutter.
- [ ] Caja de arena de herramientas seguras en móvil (lector de documentos locales, calculadora precisa, análisis de código offline, notas estructuradas).
- [ ] Integración opcional de conectores HTTP/MCP definidos por el usuario.

## Fase 3 — Memoria Persistente y Productividad Avanzada
- [ ] Base de conocimiento local e indexación rápida de contexto en Rust para conversaciones largas.
- [ ] Exportación e importación de sesiones en Markdown y JSON.
- [ ] Adjuntar imágenes y archivos en el compositor para modelos multimodales.

## Fase 4 — Distribución y Release
- [ ] Configuración de firma Release (`.keystore` vía secretos de GitHub Actions) y ofuscación ProGuard/R8.
- [ ] Generación automatizada de APK Release listo para distribución en plataformas de terceros como Uptodown.

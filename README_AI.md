# README_AI — Especificación Técnica Compacta

Documento de referencia rápida para lectura automatizada por LLMs.

## Identidad del Proyecto
- **Nombre:** Kinetik Agent (`com.kinetikagent.mobile`)
- **Objetivo:** App móvil Android (`.apk`) de chat agéntico en streaming con BYOK (Bring Your Own Key).
- **Directorio móvil:** `mobile_app/`
- **Directorio web placeholder:** `/` (`Hello World` en `src/App.tsx`, puerto `3000`)

## Versiones Fijadas
- **Flutter / Dart:** `3.50.x` / `3.14.x` (`sdk: '>=3.13.0 <4.0.0'`)
- **Rust:** `1.100.1` (`mobile_app/rust/rust-toolchain.toml`)
- **Targets Rust Android:** `aarch64-linux-android`, `armv7-linux-androideabi`, `x86_64-linux-android`
- **Bridge FFI:** `flutter_rust_bridge` `=2.13.0` (`rust_input: crate::api`, `dart_output: lib/src/rust`, `RustLib`)
- **Gradle / AGP / Kotlin:** Gradle `9.9.4` / AGP `9.3.1` / Kotlin `2.4.20` / JDK `17` / `minSdk 23`

## Contrato FFI Rust ↔ Dart (`mobile_app/rust/src/api/agent_api.rs`)
- `init_rust_engine()` (`#[frb(init)]`) → inicializa utilidades FFI.
- `get_engine_diagnostics()` (`#[frb(sync)]`) → `EngineDiagnostics { engine_version, target_arch, target_os, tls_backend }`.
- `stream_agent_chat(sink: StreamSink<AgentEvent>, config: AgentRequestConfig)` (`async`) → emite `AgentEvent { kind: AgentEventKind, label, detail, text, elapsed_ms: u32, approx_tokens: u32 }`.
- `cancel_agent_stream(request_id: String)` (`#[frb(sync)]`) → `bool`.
- `test_provider_connection(api_format, base_url, api_key, model)` (`async`) → `ConnectionTestResult { success, status_code, latency_ms: u32, summary }`.

## Formatos de Streaming SSE Soportados (`ProviderFormat`)
1. `OpenAiCompatible`: `POST .../v1/chat/completions`, header `Authorization: Bearer <key>`, parsea `choices[].delta.content` y `reasoning_content`.
2. `GeminiCompatible`: `POST .../v1beta/models/<model>:streamGenerateContent?alt=sse`, header `x-goog-api-key: <key>`, parsea `candidates[].content.parts[]` (`thought: true` -> `ThoughtDelta`).
3. `AnthropicCompatible`: `POST .../v1/messages`, headers `x-api-key: <key>` + `anthropic-version: 2023-06-01`, parsea `content_block_delta` (`thinking_delta` / `text_delta`) y `message_stop`.

## Comandos Clave (CI / Local con SDKs instalados)
```bash
# 1. Preparar Android, Gradle 9.9.4, Cargokit y bindings FRB
bash mobile_app/scripts/prepare_toolchain.sh

# 2. Descargar deps, ejecutar tests y compilar APKs Debug (universal + split ABI)
bash mobile_app/scripts/build_debug_apk.sh
```

## Salidas de Compilación (GitHub Actions: `.github/workflows/build_apk.yml`)
- `mobile_app/build/app/outputs/flutter-apk/app-debug.apk`
- `mobile_app/build/app/outputs/flutter-apk/app-armeabi-v7a-debug.apk`
- `mobile_app/build/app/outputs/flutter-apk/app-arm64-v8a-debug.apk`
- `mobile_app/build/app/outputs/flutter-apk/app-x86_64-debug.apk`

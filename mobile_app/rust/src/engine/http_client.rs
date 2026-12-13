// Constructor centralizado del cliente HTTP/TLS en Rust.
// Utiliza rustls con el proveedor criptográfico `ring` y los certificados raíz `webpki-roots`
// para evitar dependencias de OpenSSL y evitar fallos JNI de rustls-platform-verifier en Android.

use anyhow::{Context, Result};
use reqwest::Client;
use std::sync::{Arc, OnceLock};
use std::time::Duration;

static SHARED_HTTP_CLIENT: OnceLock<Client> = OnceLock::new();

pub fn get_http_client() -> Result<&'static Client> {
    if let Some(client) = SHARED_HTTP_CLIENT.get() {
        return Ok(client);
    }

    let created = build_android_safe_client()?;
    let _ = SHARED_HTTP_CLIENT.set(created);
    SHARED_HTTP_CLIENT
        .get()
        .context("No se pudo inicializar el cliente HTTP compartido")
}

// Se mantiene `ring` explícitamente porque compila de forma estable en Android 32-bit (armv7)
// sin requerir CMake/NASM ni bindgen nativo en NDK.
#[allow(deprecated)]
pub fn build_android_safe_client() -> Result<Client> {
    let provider = Arc::new(rustls::crypto::ring::default_provider());
    let _ = rustls::crypto::ring::default_provider().install_default();

    let mut root_store = rustls::RootCertStore::empty();
    root_store.extend(webpki_roots::TLS_SERVER_ROOTS.iter().cloned());

    let tls_config = rustls::ClientConfig::builder_with_provider(provider)
        .with_safe_default_protocol_versions()
        .context("No se pudieron configurar las versiones TLS seguras")?
        .with_root_certificates(root_store)
        .with_no_client_auth();

    Client::builder()
        .use_preconfigured_tls(tls_config)
        .connect_timeout(Duration::from_secs(25))
        .user_agent("KinetikAgentMobile/1.0")
        .build()
        .context("Error al construir el cliente reqwest con rustls")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn builds_http_client_without_panic() {
        let client = build_android_safe_client();
        assert!(client.is_ok());
    }
}

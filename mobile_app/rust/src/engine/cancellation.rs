// Registro de cancelación en tiempo real para flujos de streaming activos.
// Permite que el usuario pulse "Detener" en Flutter y aborte inmediatamente
// la petición HTTP y lectura de SSE dentro del runtime de Tokio.

use std::collections::HashMap;
use std::sync::{Mutex, OnceLock};
use tokio::sync::watch;

static ACTIVE_STREAMS: OnceLock<Mutex<HashMap<String, watch::Sender<bool>>>> = OnceLock::new();

fn registry() -> &'static Mutex<HashMap<String, watch::Sender<bool>>> {
    ACTIVE_STREAMS.get_or_init(|| Mutex::new(HashMap::new()))
}

pub fn register_stream(request_id: &str) -> watch::Receiver<bool> {
    let (tx, rx) = watch::channel(false);
    if let Ok(mut map) = registry().lock() {
        map.insert(request_id.to_string(), tx);
    }
    rx
}

pub fn cancel_stream(request_id: &str) -> bool {
    if let Ok(map) = registry().lock() {
        if let Some(tx) = map.get(request_id) {
            let _ = tx.send(true);
            return true;
        }
    }
    false
}

pub fn unregister_stream(request_id: &str) {
    if let Ok(mut map) = registry().lock() {
        map.remove(request_id);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn register_cancel_and_unregister_lifecycle() {
        let id = "req-unit-1";
        let rx = register_stream(id);
        assert!(!*rx.borrow());

        let cancelled = cancel_stream(id);
        assert!(cancelled);
        assert!(*rx.borrow());

        unregister_stream(id);
        assert!(!cancel_stream(id));
    }
}

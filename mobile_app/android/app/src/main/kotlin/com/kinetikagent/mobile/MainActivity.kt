// Activity principal de Android para Kinetik Agent.
// Hereda de FlutterActivity (embedding v2) para hospedar el motor Flutter
// mientras las librerías nativas Rust (.so) son cargadas vía Cargokit/FFI.

package com.kinetikagent.mobile

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity()

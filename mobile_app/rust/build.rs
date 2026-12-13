// Script de compilación de Cargo (build.rs).
// En Android NDK, asegura que la librería estándar compartida de C++ (libc++_shared)
// se enlace correctamente dentro de los binarios .so para 32 y 64 bits.

fn main() {
    #[cfg(target_os = "android")]
    println!("cargo:rustc-link-lib=c++_shared");
}

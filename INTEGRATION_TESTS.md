# Documentación de Pruebas de Integración - SkillShare

Este documento detalla el conjunto de pruebas de integración implementadas para asegurar la estabilidad de los flujos críticos de la aplicación. Se han priorizado los flujos de usuario que involucran navegación multi-pantalla y gestión de estado.

## 1. Arquitectura de Testing

Para permitir pruebas robustas y aisladas, se realizaron las siguientes mejoras en el código base:
*   **Inyección de Dependencias (DI):** Se implementó `GetIt` para gestionar las instancias de los servicios (`AuthService`, `StudentService`, `GroupService`, `FileService`). Esto permite sustituirlos por *mocks* durante los tests sin modificar la lógica de la UI.
*   **Idempotencia de Dependencias:** El método `setupDependencies()` fue modificado para no sobrescribir *mocks* ya registrados, permitiendo una configuración de tests flexible.
*   **Interceptación de Red:** Se utiliza `HttpOverrides` global para capturar llamadas de bajo nivel (como validación de JWT) y asegurar que los tests no dependan de un backend real.

---

## 2. Detalle de los Tests

### A. Flujo de Inicio de Sesión (`login_flow_test.dart`)
*   **Funcionalidad:** Valida el acceso de un usuario existente.
*   **Puntos Clave:**
    *   Verifica la carga inicial de la pantalla de login.
    *   Simula la entrada de credenciales.
    *   Usa un `MockLoginUseCase` para evitar llamadas reales a la API.
    *   Verifica la navegación exitosa al `BottomNavigationScreen` tras un login correcto.

### B. Flujo de Registro Completo (`register_flow_test.dart`)
*   **Funcionalidad:** Prueba el proceso de "onboarding" de 6 pantallas.
*   **Puntos Clave:**
    *   **Navegación:** Login -> Registro -> Bienvenida -> Datos Personales -> Mundo Académico -> Identidad -> Finalización.
    *   **Interactividad:** Prueba campos de texto, *checkboxes*, *dropdowns* (selectores de fecha/región) y botones de opción.
    *   **Mocks:** Simula tanto la creación de la cuenta de usuario como la creación del perfil de estudiante (`/api/Student`).
    *   **Robustez:** Utiliza `ensureVisible()` para manejar el scroll automático en pantallas largas.

### C. Configuración e Idioma (`settings_flow_test.dart`)
*   **Funcionalidad:** Valida la persistencia de sesión, el cambio de idioma (i18n) y el cierre de sesión.
*   **Puntos Clave:**
    *   **Persistencia:** Inicia la app simulando que el usuario ya tiene un token guardado en `SharedPreferences`.
    *   **Localización:** Cambia el idioma de Inglés a Español y verifica que los textos de la interfaz cambian instantáneamente (ej. "Settings" -> "Configuración").
    *   **Logout:** Verifica que al cerrar sesión se limpian los datos locales y se redirige a la pantalla de login en el idioma seleccionado.

### D. Explorador y Búsqueda (`explorer_flow_test.dart`)
*   **Funcionalidad:** Valida la navegación entre pestañas del Tab Bar y la lógica de filtrado de grupos.
*   **Puntos Clave:**
    *   **Mock de Datos:** Inyecta una lista controlada de grupos y categorías.
    *   **Búsqueda:** Escribe en la barra de búsqueda y valida que la UI filtra los resultados en tiempo real (mostrando coincidencias y ocultando el resto).
    *   **Reset:** Valida que al limpiar la búsqueda la lista completa vuelve a ser visible.

### E. Perfil de Usuario y Estadísticas (`profile_flow_test.dart`)
*   **Funcionalidad:** Verifica la correcta visualización de la identidad del usuario y el cálculo de sus métricas.
*   **Puntos Clave:**
    *   **Métricas Dinámicas:** Valida que la app cuenta correctamente los grupos creados por el usuario frente a los grupos a los que solo se ha unido.
    *   **Integración de Servicios:** Coordina *mocks* de tres servicios distintos (`Student`, `Groups`, `Files`) para construir la vista de perfil.
    *   **UI/UX:** Verifica la presencia de elementos de identidad como el nickname (`@user`), el centro educativo y las tarjetas de grupo.

---

## 3. Cómo Ejecutar las Pruebas

Para ejecutar todas las pruebas de integración en un emulador o dispositivo conectado:

```bash
# Ejecutar todos los tests de integración
flutter test integration_test

# Ejecutar un test específico (ejemplo: Registro)
flutter test integration_test/register_flow_test.dart
```

*Nota: Asegúrate de tener un emulador abierto o un dispositivo físico conectado antes de iniciar los comandos.*

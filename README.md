# gestfinanc · TAE Carlos 1.6

## Versión web
La página web y la app Android usan la misma calculadora y la tabla privada `public.tae_results` de Supabase. Inicia sesión con el mismo correo y contraseña en ambas para ver los resultados guardados en la nube. Los historiales locales de cada navegador/móvil son independientes hasta que inicies sesión y copies los resultados locales.

La web está en `index.html` y se publica con GitHub Pages en https://cplama.github.io/gestfinanc/ cuando Pages esté habilitado para el repositorio. En Supabase Auth, añade esa URL a Redirect URLs y configura Site URL para que los enlaces de confirmación de cuenta vuelvan a la web. La web usa solo la clave publishable; RLS protege cada usuario.

Calculadora Android de préstamos con cuotas mensuales iguales, historial local y copia privada opcional en Supabase.

## Instalar y usar
Descarga [TAE-Carlos-gestfinanc.apk](releases/TAE-Carlos-gestfinanc.apk?raw=true), cópiala al móvil y pulsa **Actualizar** sobre TAE Carlos. Android 8 o posterior. APK de desarrollo firmado con la misma clave que las versiones anteriores.

1. El cálculo y el historial local funcionan sin conexión.
2. Abre **Mi cuenta · gestfinanc**, crea una cuenta de la app con correo y contraseña y confirma el correo. Después pulsa **Entrar**.
3. Con sesión iniciada, cada resultado que confirmes guardar se conserva localmente y se copia a Supabase.
4. Para copiar los cálculos que ya tenías guardados, pulsa **Copiar historial local a mi cuenta** y confirma. No duplica entradas existentes.
5. **Resultados guardados** muestra el historial de la cuenta en ambos dispositivos. Guardar o borrar sin conexión deja una operación pendiente para el próximo acceso a Internet.
6. La sesión se conserva en el dispositivo y se renueva automáticamente. Cerrar sesión separa el historial de esa cuenta del historial local.

La sincronización se activa al guardar, abrir, volver a la pantalla o recuperar Internet y cada 30 segundos mientras está visible. Android también solicita trabajo periódico con red en segundo plano. El sistema decide cuándo ejecutarlo según batería y conectividad.

## Supabase
Proyecto: [gestfinanc](https://supabase.com/dashboard/project/zxdmqewbcrtkirzgnqly), región eu-west-1.
Tabla: `public.tae_results`. Esquema exacto aplicado: [database/schema.sql](database/schema.sql).

La clave `sb_publishable_...` del cliente es pública por diseño. **No añadir service_role, contraseñas, claves de firma ni tokens privados al repositorio.**

RLS restringe lectura, inserción y borrado al propietario identificado por Supabase Auth. Sin sesión no se puede acceder a los registros. No se otorgan UPDATE ni TRUNCATE al cliente. Los resultados son instantáneas calculadas en el cliente, no valores certificados por una entidad bancaria.

### Correo de confirmación
El proyecto tiene registro por correo habilitado y exige confirmación. El envío depende de la configuración y límites de correo de Supabase. Para usuarios ajenos al equipo del proyecto, configura SMTP propio desde Auth antes de distribuir la app. No se han enviado correos reales durante las pruebas.

El enlace de confirmación usa el destino configurado en Supabase Auth. Si tras confirmar termina en localhost o una página que no abre, vuelve a la app e inicia sesión. Para producción debe configurarse una URL de confirmación pública o enlace profundo adecuado.

## Cálculo
Modos: TIN anual o cuota conocida. Capital, meses, comisión de apertura, gastos iniciales no financiados y gastos mensuales obligatorios.
Cuotas francesas mensuales constantes; primera cuota al mes; 12 meses iguales por año, no fechas reales.
TAE: se iguala el capital neto inicial al valor actual de todos los pagos mensuales. Solo la presentación se redondea.
No cubre carencias, tipos variables, pagos finales distintos ni gastos anuales.
Referencia: [Banco de España](https://clientebancario.bde.es/pcb/es/menu-horizontal/podemosayudarte/simuladores/calculo_tae_prestamo_personal.html).
La app no determina qué gastos pertenecen legalmente a la TAE de cada contrato.

## Compilar
JDK 17, Android SDK 35, Gradle 8.9 y Android Gradle Plugin 8.7.3.
Configura ANDROID_HOME y ejecuta:
```
gradle assembleDebug lintDebug
node tests/finance.cjs
```
Para generar el wrapper si no tienes configuración de Android Studio: `gradle wrapper --gradle-version 8.9`.
La primera resolución de dependencias necesita Internet. Firma una versión release propia para distribución comercial.

## Validación de esta entrega
- Compilación assembleDebug y lintDebug correctas. Firma verificada.
- Pruebas numéricas, validación de entradas e historial local.
- Flujos de cuenta y nube probados con respuestas simuladas: subida, lectura, deduplicación, borrado confirmado, error de red y cierre de sesión.
- RLS probado sobre la base real con dos usuarios temporales en una transacción revertida: aislamiento de lectura/escritura/borrado. No quedan datos de prueba.
- API REST real rechaza lecturas anónimas (401). Asesor de seguridad de Supabase sin avisos.
- No probado aún en un móvil físico ni con un registro real y entrega de correo.


## Versión 1.3: base de intereses por días
Modo mensual por defecto: conserva TIN/12 y 12 pagos por año. Nuevo modo por días: elige base 350/360/365/366 u otro entero (1–1000), intervalo fijo entre cuotas (1–366 días) y número de cuotas. Tipo por periodo = TIN/100 × días/base. La TAE se anualiza separadamente con 365/días periodos por año, no con la base comercial. Con cuota conocida, la base de intereses no interviene y se desactiva. No usa fechas reales ni ajusta por bisiestos. Guardado local y Supabase conservan el modo, intervalo, base y resumen. Las entradas antiguas mantienen su cálculo mensual sin recalcularse. Cambiar la base no garantiza reproducir una oferta bancaria.

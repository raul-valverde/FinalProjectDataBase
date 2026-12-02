# Guion de la presentación – Equipo 7

**Integrantes:** Raúl Valverde (líder), Kellys Bellanger, Nora Obregon y Jesser Rodriguez · **Duración:** ~15 min. Las diapositivas *En ejecución* son capturas reales de SSMS, así que no hace falta abrir la base durante la exposición.

| Integrante | Diapositivas | Tema |
|---|---|---|
| Raúl Valverde (líder) | 1-4 y 19-20 | Presentación, negocio, requerimientos, versiones y conclusiones |
| Kellys Bellanger | 5-8 | Modelo ER, tablas, captura de la base y tipos de datos |
| Jesser Rodriguez | 9-14 | Restricciones, rutas activas, flujo de estados y pruebas (con capturas) |
| Nora Obregon | 15-18 | Índices, datos de prueba y validación (con captura) |

## Diapositiva 1: Gestión de Logística y Distribución

**RAÚL:** Buenos días. Soy Raúl Valverde, líder del Equipo 7, y me acompañan Kellys Bellanger, Nora Obregon y Jesser Rodriguez. Nuestro caso es una empresa de logística y distribución de mercancías. Vamos a presentarles la base de datos que diseñamos e implementamos en SQL Server, que llamamos LogisticaEq7. Como pide la consigna, no hay aplicación ni página web: todo lo que vamos a mostrar vive dentro del motor de base de datos.

## Diapositiva 2: Agenda y reparto

**RAÚL:** La presentación tiene cuatro partes. Yo explico el negocio y los requerimientos. Kellys presenta el modelo de datos y los tipos de datos. Jesser explica las restricciones de integridad, las reglas de negocio y las pruebas. Nora presenta los índices, los datos de prueba y las consultas de validación. Al final yo cierro con el control de versiones y las conclusiones. En cada parte vamos a mostrar capturas reales de la base de datos ejecutándose en SQL Server Management Studio.

## Diapositiva 3: El negocio: mover mercancía con trazabilidad total

**RAÚL:** La empresa recibe solicitudes de envío de sus clientes, clasifica los paquetes, planifica rutas, asigna vehículos y conductores y da seguimiento hasta la entrega. Lo más importante para el negocio es la trazabilidad: en cualquier momento hay que poder responder tres preguntas sobre un envío: en qué estado está, dónde está y quién es el responsable. Además, la empresa necesita conservar todo el historial de cambios, por ejemplo para reclamos o auditorías.

## Diapositiva 4: Requerimientos y cómo los resolvimos

**RAÚL:** Estos son los requerimientos agrupados en seis bloques. Un cliente puede tener muchos envíos y un envío muchos paquetes. Cada envío tiene origen y destino. Las rutas tienen vehículo y personal. Hay una regla fuerte: ni un vehículo ni un conductor pueden estar en dos rutas activas al mismo tiempo. Hay que guardar el estado actual y todo el historial, con los seis estados que pide el caso. Y las búsquedas por código de seguimiento, cliente, fecha y estado deben ser rápidas. Ahora Kellys les va a mostrar cómo se ve esto en el modelo de datos.

## Diapositiva 5: Modelo entidad-relación: 10 tablas, 22 relaciones

**KELLYS:** Este es nuestro diagrama entidad-relación. Tenemos diez tablas, que es el máximo que pide la consigna, y veintidós claves foráneas, cuando el mínimo eran cinco. En el centro está Envío, que es la tabla principal: se relaciona con el cliente que lo solicita, con las ubicaciones de origen, destino y ubicación actual, con su estado actual, con la ruta y con el empleado responsable. Alrededor están Paquete, el Historial de estados y Entrega. A la derecha está la parte operativa: Ruta, RecursoTransporte y Empleado.

## Diapositiva 6: Las 10 tablas y su función

**KELLYS:** Aquí está la función de cada tabla. EstadoEnvio es un catálogo con los seis estados: recibido, clasificado, en tránsito, en reparto, entregado e incidencia. Cliente, Ubicación, Empleado y RecursoTransporte son los datos maestros. Ruta junta un vehículo, un conductor y opcionalmente un auxiliar. Envío, destacado en azul, guarda la solicitud y la foto actual: estado, ubicación lógica y responsable. Paquete guarda peso, dimensiones y contenido. El Historial guarda cada cambio de estado y Entrega registra la fecha y hora exacta y quién recibió.

## Diapositiva 7: En ejecución: LogisticaEq7 en SQL Server

**KELLYS:** Esta es una captura real de SQL Server Management Studio con nuestra base LogisticaEq7. A la izquierda, en el Explorador de objetos, se ven las diez tablas. La primera consulta cuenta las filas de cada tabla y la segunda lee el catálogo del sistema para confirmar que tenemos 22 claves foráneas, 32 restricciones CHECK y 9 índices adicionales.

## Diapositiva 8: Decisiones sobre tipos de datos

**KELLYS:** Elegimos cada tipo de dato con un motivo. Las claves primarias son INT IDENTITY porque son pequeñas y secuenciales. El historial usa BIGINT porque es la tabla que más crece. Los estados son TINYINT porque solo hay seis. Usamos DECIMAL para pesos, medidas y dinero, porque FLOAT tiene errores de redondeo. Las fechas con hora son DATETIME2 con precisión al segundo. Los nombres y direcciones son NVARCHAR por las tildes y la ñ. El código de seguimiento es CHAR de 12, generado automáticamente con una secuencia. Además el volumen del paquete es una columna calculada, así nunca queda mal. Le paso la palabra a Jesser, que explicará las restricciones.

## Diapositiva 9: Restricciones de integridad

**JESSER:** La integridad la garantizamos con restricciones dentro del motor. Tenemos diez claves primarias, veintidós foráneas, diez UNIQUE, treinta y dos CHECK y dos triggers. Por ejemplo: un paquete no puede pesar cero ni negativo; el origen de un envío no puede ser igual al destino; un conductor tiene que tener licencia registrada. Los UNIQUE impiden códigos de seguimiento o placas repetidas. Y gracias a las claves foráneas no se puede borrar un cliente que tiene envíos, porque perderíamos la trazabilidad.

## Diapositiva 10: Regla clave: una sola ruta activa por vehículo y conductor

**JESSER:** La regla más interesante del caso es que un vehículo y un conductor no pueden estar en dos rutas activas a la vez. Lo resolvimos con un índice único filtrado: el índice solo incluye las rutas cuyo estado es ACTIVA. Entonces un camión puede aparecer en muchas rutas finalizadas, pero si intento ponerlo en una segunda ruta activa, SQL Server da error de clave duplicada. Es declarativo, no se puede saltar y funciona aunque dos usuarios lo intenten al mismo tiempo. Además, con una clave foránea compuesta por empleado y rol, garantizamos que solo un empleado con rol CONDUCTOR pueda ser asignado como conductor.

## Diapositiva 11: En ejecución: SQL Server rechaza la segunda ruta activa

**JESSER:** Esta es una captura real en SQL Server Management Studio. Intentamos crear una nueva ruta activa con el camión de placa M 123-456, que ya está en la ruta activa R-2611-007. Como ven en rojo, SQL Server rechaza la operación con el error 2601, clave duplicada en el índice UX_Ruta_RecursoActivo. La regla se cumple sin una sola línea de código de aplicación.

## Diapositiva 12: Flujo de estados e historial automático

**JESSER:** Este es el ciclo de vida de un envío. El flujo normal es recibido, clasificado, en tránsito, en reparto y entregado. La incidencia puede ocurrir en cualquier momento, por ejemplo si el destinatario no está, y obliga a escribir una observación. El procedimiento sp_CambiarEstadoEnvio valida que no se salten estados. Lo más importante: el historial lo escribe un trigger. Así, no importa desde dónde se cambie el estado, el historial siempre se guarda. Y otro trigger hace que el historial sea de solo lectura. Entregado es un estado final y solo se alcanza registrando la entrega con fecha y hora. Ahora les muestro cómo probamos todas estas reglas.

## Diapositiva 13: Pruebas de integridad: los datos inválidos no entran

**JESSER:** Además probamos que las reglas funcionan. Preparamos diecisiete intentos de meter datos inválidos, cada uno dentro de una transacción que se revierte para no ensuciar la base. Los diecisiete fueron rechazados: poner un vehículo o un conductor en dos rutas activas, asignar un auxiliar como conductor, saltarse estados, modificar un envío ya entregado, borrar el historial o registrar un paquete con peso negativo, entre otros. También hay un caso positivo que lleva un envío nuevo desde recibido hasta entregado. Aquí está la ejecución real en SSMS.

## Diapositiva 14: En ejecución: las 17 pruebas de integridad en SSMS

**JESSER:** Aquí está el script de pruebas ejecutado en SSMS. En la pestaña Mensajes cada línea dice OK, el nombre de la prueba y debajo el error real que dio SQL Server: el índice de rutas activas, la clave foránea del conductor, el CHECK de origen y destino, el CHECK del peso, el UNIQUE del código de seguimiento, y así hasta las diecisiete. Con esto termino mi parte; le paso la palabra a Nora, que presenta los índices.

## Diapositiva 15: Índices adicionales y su justificación

**NORA:** La consigna pide tres índices adicionales justificados; nosotros creamos cinco. La búsqueda por código de seguimiento ya es eficiente porque la restricción UNIQUE crea un índice. Para cliente creamos un índice por cliente y fecha, para mostrar sus envíos ya ordenados. Para el tablero operativo, uno por estado y fecha: primero la igualdad y luego el rango. Para reportes, uno solo por fecha. También indexamos el historial por envío y fecha, y la clave foránea de paquete, porque SQL Server no indexa las claves foráneas automáticamente. Usamos INCLUDE para que el índice cubra la consulta sin volver a la tabla.

## Diapositiva 16: Datos de prueba realistas

**NORA:** Cargamos datos suficientes para probar todo: quince clientes, doce ubicaciones reales de Nicaragua, dieciséis empleados, ocho vehículos, trece rutas, cuarenta envíos y ochenta paquetes. Lo importante es que los cambios de estado los hicimos con los mismos procedimientos almacenados, así que el historial de ciento sesenta y siete registros lo generó el trigger, igual que pasaría en la vida real. Como ven en el gráfico, hay envíos en todos los estados, incluidas dos incidencias abiertas, y dos envíos que tuvieron una incidencia y luego se entregaron. Ahora les muestro las consultas de validación.

## Diapositiva 17: Validación: seguimiento del envío LD7000100005

**NORA:** Para validar, escribimos consultas para cada búsqueda que pide el caso. Este es el resultado real de la consulta por código de seguimiento: la línea de tiempo completa del envío LD7000100005. Se recibió, se clasificó, salió en la ruta R-2611-005, tuvo una incidencia porque el destinatario no estaba, se reprogramó y se entregó a Ricardo Téllez el 7 de noviembre a las 10 de la mañana. Cada paso tiene fecha, hora, ubicación y responsable. También tenemos consultas por cliente, por rango de fechas y por estado, y cuatro chequeos de consistencia que devuelven cero errores.

## Diapositiva 18: En ejecución: seguimiento del envío LD7000100005

**NORA:** Y esta es la ejecución real de la consulta por código de seguimiento. El primer resultado viene de la vista vw_SeguimientoEnvio: estado actual entregado, en la sucursal Masaya, responsable Ernesto Lacayo, ruta y vehículo. El segundo resultado es el historial completo, con las seis filas que generó el trigger. Le paso la palabra a Raúl para el cierre.

## Diapositiva 19: Control de versiones con Git

**RAÚL:** Todo el proyecto está en un repositorio Git con tres versiones etiquetadas. La versión 1.0 tiene el diseño: las diez tablas con sus claves y restricciones. La 2.0 agrega los índices, triggers, procedimientos, la vista y los datos de prueba. La 3.0 agrega las consultas de validación, las pruebas de integridad, el documento técnico y esta presentación. Cualquiera puede clonar el repositorio y ejecutar los scripts del 01 al 06, o el script ejecutar_todo.

## Diapositiva 20: Conclusiones

**RAÚL:** En conclusión, la base de datos cumple todos los requerimientos: tiene trazabilidad completa con historial que no se puede alterar, las reglas de negocio más importantes se cumplen dentro del motor y no dependen de una aplicación, las consultas críticas están indexadas y lo comprobamos con pruebas. Muchas gracias, quedamos atentos a sus preguntas.


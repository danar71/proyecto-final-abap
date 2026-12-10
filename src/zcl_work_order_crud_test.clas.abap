CLASS zcl_work_order_crud_test DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_crud TYPE REF TO zcl_work_order_crud_handler.

    METHODS:
      setup_master_data,
      test_create_work_order IMPORTING io_out TYPE REF TO if_oo_adt_classrun_out,
      test_read_work_order   IMPORTING io_out TYPE REF TO if_oo_adt_classrun_out,
      test_update_work_order IMPORTING io_out TYPE REF TO if_oo_adt_classrun_out,
      test_delete_work_order IMPORTING io_out TYPE REF TO if_oo_adt_classrun_out.
ENDCLASS.



CLASS zcl_work_order_crud_test IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    mo_crud = NEW #( ).

    out->write( '=== INICIANDO PRUEBAS DE GESTIÓN DE ÓRDENES DE TRABAJO ===' ).

    " 1. Preparar datos maestros (Clientes y Técnicos)
    setup_master_data( ).
    out->write( '1. Datos maestros de prueba cargados (Clientes y Técnicos).' ).
    out->write( '------------------------------------------------------------' ).

    " 2. Probar Creación (CREATE)
    test_create_work_order( out ).
    out->write( '------------------------------------------------------------' ).

    " 3. Probar Lectura (READ)
    test_read_work_order( out ).
    out->write( '------------------------------------------------------------' ).

    " 4. Probar Actualización + Historial (UPDATE)
    test_update_work_order( out ).
    out->write( '------------------------------------------------------------' ).

    " 5. Probar Eliminación y Reglas de Integridad (DELETE)
    test_delete_work_order( out ).
    out->write( '=== FIN DE LAS PRUEBAS ===' ).
  ENDMETHOD.

    METHOD setup_master_data.
    " Limpiar tablas para que la prueba siempre corra limpia
    DELETE FROM ztb_wo_hist.
    DELETE FROM ztb_work_order.
    DELETE FROM ztb_customer.
    DELETE FROM ztb_technician.

    " Insertar Clientes de prueba
    DATA lt_customers TYPE STANDARD TABLE OF ztb_customer.
    lt_customers = VALUE #(
      ( customer_id = '00000001' name = 'Empresa Tech S.A.' address = 'Av. Principal 123' phone = '8095550101' )
      ( customer_id = '00000002' name = 'Comercial Global'  address = 'Calle Segunda 45'  phone = '8095550202' )
    ).
    INSERT ztb_customer FROM TABLE @lt_customers.

    " Insertar Técnicos de prueba
    DATA lt_technicians TYPE STANDARD TABLE OF ztb_technician.
    lt_technicians = VALUE #(
      ( technician_id = '00000101' name = 'Carlos Pérez' specialty = 'Redes y Servidores' )
      ( technician_id = '00000102' name = 'Ana Gómez'    specialty = 'Soporte Hardware' )
    ).
    INSERT ztb_technician FROM TABLE @lt_technicians.
  ENDMETHOD.


  METHOD test_create_work_order.
    io_out->write( '2. PRUEBA CREATE (Creación de Órdenes):' ).

    " Caso válido 1: Orden 1001
    DATA(lv_ok1) = mo_crud->create_work_order(
      iv_work_order_id = '0000001001'
      iv_customer_id   = '00000001'
      iv_technician_id = '00000101'
      iv_priority      = 'A'
      iv_description   = 'Falla en servidor principal' ).
    io_out->write( |   - Orden 1001 (Válida): { COND string( WHEN lv_ok1 = abap_true THEN 'CREADA OK' ELSE 'ERROR' ) }| ).

    " Caso válido 2: Orden 1002 (Para probar borrado limpio más adelante)
    DATA(lv_ok2) = mo_crud->create_work_order(
      iv_work_order_id = '0000001002'
      iv_customer_id   = '00000002'
      iv_technician_id = '00000102'
      iv_priority      = 'B'
      iv_description   = 'Mantenimiento preventivo PC' ).
    io_out->write( |   - Orden 1002 (Válida): { COND string( WHEN lv_ok2 = abap_true THEN 'CREADA OK' ELSE 'ERROR' ) }| ).

    " Caso inválido: Cliente inexistente (99999999)
    DATA(lv_fail) = mo_crud->create_work_order(
      iv_work_order_id = '0000001003'
      iv_customer_id   = '99999999'
      iv_technician_id = '00000101'
      iv_priority      = 'A'
      iv_description   = 'Orden inválida' ).
    io_out->write( |   - Orden 1003 (Cliente falso - debe fallar): { COND string( WHEN lv_fail = abap_false THEN 'BLOQUEADA OK' ELSE 'ERROR' ) }| ).
  ENDMETHOD.

    METHOD test_read_work_order.
    io_out->write( '3. PRUEBA READ (Lectura de Orden 1001):' ).

    DATA ls_order TYPE ztb_work_order.

    IF mo_crud->read_work_order( EXPORTING iv_work_order_id = '0000001001'
                                 IMPORTING es_work_order    = ls_order ) = abap_true.
      io_out->write( |   - Encontrada: ID { ls_order-work_order_id } \| Estado: { ls_order-status } \| Desc: { ls_order-description }| ).
    ELSE.
      io_out->write( '   - Error: No se encontró la orden 1001.' ).
    ENDIF.
  ENDMETHOD.


  METHOD test_update_work_order.
    io_out->write( '4. PRUEBA UPDATE (Actualización y Registro de Historial):' ).

    " Cambiar estado de Orden 1001 a 'CO' (Completada) -> Esto genera historial automáticamente
    DATA(lv_upd) = mo_crud->update_work_order(
      iv_work_order_id = '0000001001'
      iv_status        = 'CO'
      iv_description   = 'Servidor reparado y operativo' ).

    io_out->write( |   - Actualización Orden 1001 a CO: { COND string( WHEN lv_upd = abap_true THEN 'ACTUALIZADA OK (Historial generado)' ELSE 'ERROR' ) }| ).
  ENDMETHOD.

  METHOD test_delete_work_order.
    io_out->write( '5. PRUEBA DELETE (Eliminación e Integridad Referencial):' ).

    " Intento 1: Borrar Orden 1001 (Tiene historial por el Update anterior -> DEBE FALLAR)
    DATA(lv_del_1001) = mo_crud->delete_work_order( '0000001001' ).
    io_out->write( |   - Intentar borrar Orden 1001 (con historial): { COND string( WHEN lv_del_1001 = abap_false THEN 'BLOQUEADA OK (Integridad protegida)' ELSE 'ERROR' ) }| ).

    " Intento 2: Borrar Orden 1002 (NO tiene historial -> DEBE FUNCIONAR)
    DATA(lv_del_1002) = mo_crud->delete_work_order( '0000001002' ).
    io_out->write( |   - Intentar borrar Orden 1002 (sin historial): { COND string( WHEN lv_del_1002 = abap_true THEN 'ELIMINADA OK' ELSE 'ERROR' ) }| ).
  ENDMETHOD.

ENDCLASS.


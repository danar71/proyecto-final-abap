CLASS zcl_work_order_crud_handler DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    METHODS:
      constructor,

      create_work_order
        IMPORTING
          iv_work_order_id  TYPE ztb_work_order-work_order_id
          iv_customer_id    TYPE ztb_work_order-customer_id
          iv_technician_id  TYPE ztb_work_order-technician_id
          iv_priority       TYPE ztb_work_order-priority
          iv_description    TYPE ztb_work_order-description
        RETURNING
          VALUE(rv_success) TYPE abap_bool,

      read_work_order
        IMPORTING
          iv_work_order_id TYPE ztb_work_order-work_order_id
        EXPORTING
          es_work_order    TYPE ztb_work_order
        RETURNING
          VALUE(rv_found)  TYPE abap_bool,

      update_work_order
        IMPORTING
          iv_work_order_id  TYPE ztb_work_order-work_order_id
          iv_status         TYPE ztb_work_order-status
          iv_description    TYPE ztb_work_order-description OPTIONAL
        RETURNING
          VALUE(rv_success) TYPE abap_bool,

      delete_work_order
        IMPORTING
          iv_work_order_id  TYPE ztb_work_order-work_order_id
        RETURNING
          VALUE(rv_success) TYPE abap_bool.

  PRIVATE SECTION.
    DATA mo_validator TYPE REF TO zcl_work_order_validator.

    METHODS log_history
      IMPORTING
        iv_work_order_id      TYPE ztb_wo_hist-work_order_id
        iv_change_description TYPE ztb_wo_hist-change_description.
ENDCLASS.



CLASS zcl_work_order_crud_handler IMPLEMENTATION.

  METHOD constructor.
    mo_validator = NEW #( ).
  ENDMETHOD.

  METHOD create_work_order.
    " 1. Validar antes de insertar
    IF mo_validator->validate_create_order(
         iv_customer_id   = iv_customer_id
         iv_technician_id = iv_technician_id
         iv_priority      = iv_priority ) = abap_false.
      rv_success = abap_false.
      RETURN.
    ENDIF.

    " 2. Preparar estructura e insertar en BD
    DATA(ls_order) = VALUE ztb_work_order(
      work_order_id = iv_work_order_id
      customer_id   = iv_customer_id
      technician_id = iv_technician_id
      creation_date = cl_abap_context_info=>get_system_date( )
      status        = 'PE' " Pendiente por defecto al crear
      priority      = iv_priority
      description   = iv_description ).

    INSERT ztb_work_order FROM @ls_order.
    IF sy-subrc = 0.
      rv_success = abap_true.
    ENDIF.
  ENDMETHOD.

  METHOD read_work_order.
    SELECT SINGLE *
      FROM ztb_work_order
      WHERE work_order_id = @iv_work_order_id
      INTO @es_work_order.

    rv_found = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD update_work_order.
    " 1. Validar que la orden exista y el estado sea válido
    IF mo_validator->validate_update_order(
         iv_work_order_id = iv_work_order_id
         iv_status        = iv_status ) = abap_false.
      rv_success = abap_false.
      RETURN.
    ENDIF.

    " 2. Actualizar registro en BD
    IF iv_description IS SUPPLIED AND iv_description IS NOT INITIAL.
      UPDATE ztb_work_order
        SET status      = @iv_status,
            description = @iv_description
        WHERE work_order_id = @iv_work_order_id.
    ELSE.
      UPDATE ztb_work_order
        SET status = @iv_status
        WHERE work_order_id = @iv_work_order_id.
    ENDIF.

    IF sy-subrc = 0.
      rv_success = abap_true.
      " 3. Registrar en el historial
      log_history( iv_work_order_id      = iv_work_order_id
                   iv_change_description = |Estado actualizado a { iv_status }| ).
    ENDIF.
  ENDMETHOD.

  METHOD delete_work_order.
    " 1. Validar que exista y NO tenga historial
    IF mo_validator->validate_delete_order( iv_work_order_id ) = abap_false.
      rv_success = abap_false.
      RETURN.
    ENDIF.

    " 2. Eliminar registro
    DELETE FROM ztb_work_order WHERE work_order_id = @iv_work_order_id.
    rv_success = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD log_history.
    " Generar un ID aleatorio numérico para el historial
    DATA(lv_rand) = cl_abap_random_int=>create(
      seed = cl_abap_random=>seed( )
      min  = 1
      max  = 999999999 )->get_next( ).

    DATA(ls_hist) = VALUE ztb_wo_hist(
      history_id         = lv_rand
      work_order_id      = iv_work_order_id
      modification_date  = cl_abap_context_info=>get_system_date( )
      change_description = iv_change_description ).

    INSERT ztb_wo_hist FROM @ls_hist.
  ENDMETHOD.

ENDCLASS.


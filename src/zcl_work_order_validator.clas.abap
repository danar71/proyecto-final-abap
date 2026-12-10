CLASS zcl_work_order_validator DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    METHODS:
      validate_create_order
        IMPORTING
          iv_customer_id   TYPE ztb_work_order-customer_id
          iv_technician_id TYPE ztb_work_order-technician_id
          iv_priority      TYPE ztb_work_order-priority
        RETURNING
          VALUE(rv_valid)  TYPE abap_bool,

      validate_update_order
        IMPORTING
          iv_work_order_id TYPE ztb_work_order-work_order_id
          iv_status        TYPE ztb_work_order-status
        RETURNING
          VALUE(rv_valid)  TYPE abap_bool,

      validate_delete_order
        IMPORTING
          iv_work_order_id TYPE ztb_work_order-work_order_id
        RETURNING
          VALUE(rv_valid)  TYPE abap_bool.

  PRIVATE SECTION.
    METHODS:
      check_customer_exists
        IMPORTING
          iv_customer_id   TYPE ztb_customer-customer_id
        RETURNING
          VALUE(rv_exists) TYPE abap_bool,

      check_technician_exists
        IMPORTING
          iv_technician_id TYPE ztb_technician-technician_id
        RETURNING
          VALUE(rv_exists) TYPE abap_bool,

      check_order_exists
        IMPORTING
          iv_work_order_id TYPE ztb_work_order-work_order_id
        RETURNING
          VALUE(rv_exists) TYPE abap_bool,

      check_order_history
        IMPORTING
          iv_work_order_id TYPE ztb_wo_hist-work_order_id
        RETURNING
          VALUE(rv_has_hist) TYPE abap_bool.
ENDCLASS.



CLASS zcl_work_order_validator IMPLEMENTATION.

  METHOD validate_create_order.
    " 1. Verificar que el cliente y el técnico existan en sus tablas maestras
    DATA(lv_cust_ok) = check_customer_exists( iv_customer_id ).
    DATA(lv_tech_ok) = check_technician_exists( iv_technician_id ).

    " 2. Verificar que la prioridad sea válida (A = Alta, B = Baja)
    DATA(lv_prio_ok) = xsdbool( iv_priority = 'A' OR iv_priority = 'B' ).

    IF lv_cust_ok = abap_true AND lv_tech_ok = abap_true AND lv_prio_ok = abap_true.
      rv_valid = abap_true.
    ELSE.
      rv_valid = abap_false.
    ENDIF.
  ENDMETHOD.

  METHOD validate_update_order.
    " 1. Verificar que la orden de trabajo exista
    DATA(lv_order_ok) = check_order_exists( iv_work_order_id ).

    " 2. Verificar que el estado sea válido (PE = Pendiente, CO = Completada)
    DATA(lv_stat_ok)  = xsdbool( iv_status = 'PE' OR iv_status = 'CO' ).

    IF lv_order_ok = abap_true AND lv_stat_ok = abap_true.
      rv_valid = abap_true.
    ELSE.
      rv_valid = abap_false.
    ENDIF.
  ENDMETHOD.

  METHOD validate_delete_order.
    " 1. La orden debe existir
    DATA(lv_order_ok) = check_order_exists( iv_work_order_id ).

    " 2. No debe tener registros asociados en el historial
    DATA(lv_has_hist) = check_order_history( iv_work_order_id ).

    IF lv_order_ok = abap_true AND lv_has_hist = abap_false.
      rv_valid = abap_true.
    ELSE.
      rv_valid = abap_false.
    ENDIF.
  ENDMETHOD.

  METHOD check_customer_exists.
    SELECT SINGLE @abap_true
      FROM ztb_customer
      WHERE customer_id = @iv_customer_id
      INTO @rv_exists.
  ENDMETHOD.

  METHOD check_technician_exists.
    SELECT SINGLE @abap_true
      FROM ztb_technician
      WHERE technician_id = @iv_technician_id
      INTO @rv_exists.
  ENDMETHOD.

  METHOD check_order_exists.
    SELECT SINGLE @abap_true
      FROM ztb_work_order
      WHERE work_order_id = @iv_work_order_id
      INTO @rv_exists.
  ENDMETHOD.

  METHOD check_order_history.
    SELECT SINGLE @abap_true
      FROM ztb_wo_hist
      WHERE work_order_id = @iv_work_order_id
      INTO @rv_has_hist.
  ENDMETHOD.

ENDCLASS.


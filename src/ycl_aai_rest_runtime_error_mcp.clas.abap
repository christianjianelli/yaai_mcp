CLASS ycl_aai_rest_runtime_error_mcp DEFINITION INHERITING FROM ycl_aai_rest_base
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    METHODS yif_aai_rest_resource~read REDEFINITION.

  PROTECTED SECTION.

  PRIVATE SECTION.

    METHODS _get_action
      IMPORTING
                i_o_request     TYPE REF TO if_http_request
      RETURNING VALUE(r_action) TYPE string.

    METHODS _search
      IMPORTING
                i_o_request       TYPE REF TO if_http_request
      RETURNING VALUE(r_response) TYPE string.

    "Accepts YYYY-MM-DD and YYYYMMDD
    METHODS _convert_date
      IMPORTING
        i_value TYPE string
      EXPORTING
        e_date  TYPE d
        e_error TYPE string.

    "Accepts HH:MM, HH:MM:SS, HHMM and HHMMSS
    METHODS _convert_time
      IMPORTING
        i_value   TYPE string
        i_seconds TYPE string
      EXPORTING
        e_time    TYPE t
        e_error   TYPE string.

ENDCLASS.



CLASS ycl_aai_rest_runtime_error_mcp IMPLEMENTATION.

  METHOD yif_aai_rest_resource~read.

    DATA l_response TYPE string.

    DATA(l_action) = me->_get_action( i_o_request ).

    CASE l_action.

      WHEN space.

        l_response = me->_search( i_o_request ).

      WHEN 'READ'.

        l_response = NEW ycl_aai_fc_runtime_error_tools( )->read( i_id = i_o_request->get_form_field( name = 'id' ) ).

      WHEN OTHERS.

        i_o_response->set_status(
          EXPORTING
            code   = '400'
            reason = |Unknown action { l_action }|
        ).

        RETURN.

    ENDCASE.

    i_o_response->set_content_type( content_type = 'text/plain' ).

    i_o_response->set_cdata(
      EXPORTING
        data = l_response
    ).

  ENDMETHOD.

  METHOD _get_action.

    DATA lt_path_info TYPE string_table.

    CLEAR r_action.

    DATA(l_path_info) = i_o_request->get_header_field( name = '~path_info' ).

    SHIFT l_path_info LEFT BY 1 PLACES.

    SPLIT l_path_info AT '/' INTO TABLE lt_path_info.

    IF lines( lt_path_info ) > 1.

      "The second URL parameter is expected to be the action identifier
      r_action = to_upper( lt_path_info[ 2 ] ).

    ENDIF.

  ENDMETHOD.

  METHOD _search.

    DATA l_max_rows TYPE i.

    me->_convert_date(
      EXPORTING
        i_value = i_o_request->get_form_field( name = 'date_from' )
      IMPORTING
        e_date  = DATA(l_date_from)
        e_error = r_response ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    me->_convert_date(
      EXPORTING
        i_value = i_o_request->get_form_field( name = 'date_to' )
      IMPORTING
        e_date  = DATA(l_date_to)
        e_error = r_response ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    me->_convert_time(
      EXPORTING
        i_value   = i_o_request->get_form_field( name = 'time_from' )
        i_seconds = `00`
      IMPORTING
        e_time    = DATA(l_time_from)
        e_error   = r_response ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    DATA(l_time_to_text) = i_o_request->get_form_field( name = 'time_to' ).

    IF l_time_to_text IS INITIAL.
      l_time_to_text = `235959`.
    ENDIF.

    me->_convert_time(
      EXPORTING
        i_value   = l_time_to_text
        i_seconds = `59`
      IMPORTING
        e_time    = DATA(l_time_to)
        e_error   = r_response ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    DATA(l_max_rows_text) = condense( i_o_request->get_form_field( name = 'max_rows' ) ).

    IF l_max_rows_text IS INITIAL.

      l_max_rows = ycl_aai_fc_runtime_error_tools=>mc_default_max_rows.

    ELSEIF matches( val = l_max_rows_text regex = '[0-9]{1,5}' ).

      l_max_rows = l_max_rows_text.

    ELSE.

      r_response = |The maximum number of rows { l_max_rows_text } is invalid. Use a number from 1 to { ycl_aai_fc_runtime_error_tools=>mc_max_rows }.|.

      RETURN.

    ENDIF.

    r_response = NEW ycl_aai_fc_runtime_error_tools( )->search( i_date_from = l_date_from
                                                                i_time_from = l_time_from
                                                                i_date_to   = l_date_to
                                                                i_time_to   = l_time_to
                                                                i_user      = i_o_request->get_form_field( name = 'user' )
                                                                i_program   = i_o_request->get_form_field( name = 'program' )
                                                                i_error_id  = i_o_request->get_form_field( name = 'error_id' )
                                                                i_max_rows  = l_max_rows ).

  ENDMETHOD.

  METHOD _convert_date.

    CLEAR: e_date, e_error.

    DATA(l_value) = condense( i_value ).

    IF l_value IS INITIAL.
      RETURN.
    ENDIF.

    IF matches( val = l_value regex = '\d{4}-\d{2}-\d{2}|\d{8}' ).

      e_date = replace( val = l_value sub = `-` with = `` occ = 0 ).

      CALL FUNCTION 'DATE_CHECK_PLAUSIBILITY'
        EXPORTING
          date                      = e_date
        EXCEPTIONS
          plausibility_check_failed = 1
          OTHERS                    = 2.

      IF sy-subrc = 0.
        RETURN.
      ENDIF.

    ENDIF.

    CLEAR e_date.

    e_error = |The date { l_value } is invalid. Use the format YYYY-MM-DD.|.

  ENDMETHOD.

  METHOD _convert_time.

    CLEAR: e_time, e_error.

    DATA(l_value) = condense( i_value ).

    IF l_value IS INITIAL.
      RETURN.
    ENDIF.

    DATA(l_time) = replace( val = l_value sub = `:` with = `` occ = 0 ).

    IF strlen( l_time ) = 4.
      l_time = l_time && i_seconds.
    ENDIF.

    IF NOT matches( val = l_time regex = '([01]\d|2[0-3])[0-5]\d[0-5]\d' ).

      e_error = |The time { l_value } is invalid. Use the format HH:MM or HH:MM:SS.|.

      RETURN.

    ENDIF.

    e_time = l_time.

  ENDMETHOD.

ENDCLASS.


CLASS ycl_aai_rest_transaction_mcp DEFINITION INHERITING FROM ycl_aai_rest_base
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    "The values are strings, so that invalid values are refused instead of truncated
    TYPES: BEGIN OF ty_request_s,
             transaction_code  TYPE string,
             short_description TYPE string,
             program           TYPE string,
             screen_number     TYPE string,
             package           TYPE string,
             language          TYPE string,
             transport_request TYPE string,
           END OF ty_request_s.

    METHODS yif_aai_rest_resource~create REDEFINITION.

    METHODS yif_aai_rest_resource~read REDEFINITION.

    METHODS yif_aai_rest_resource~update REDEFINITION.

    METHODS yif_aai_rest_resource~delete REDEFINITION.

  PROTECTED SECTION.

  PRIVATE SECTION.

    CONSTANTS: mc_max_length_transaction TYPE i VALUE 20,
               mc_max_length_description TYPE i VALUE 36,
               mc_max_length_program     TYPE i VALUE 40,
               mc_max_length_package     TYPE i VALUE 30,
               mc_max_length_request     TYPE i VALUE 20.

    METHODS _get_action
      IMPORTING
                i_o_request     TYPE REF TO if_http_request
      RETURNING VALUE(r_action) TYPE string.

    METHODS _get_payload
      IMPORTING
                i_o_request        TYPE REF TO if_http_request
      RETURNING VALUE(r_s_request) TYPE ty_request_s.

    METHODS _get_form_fields
      IMPORTING
                i_o_request        TYPE REF TO if_http_request
      RETURNING VALUE(r_s_request) TYPE ty_request_s.

    METHODS _normalize
      CHANGING
        ch_s_request TYPE ty_request_s.

    METHODS _check_lengths
      IMPORTING
                i_s_request    TYPE ty_request_s
      RETURNING VALUE(r_error) TYPE string.

    METHODS _check_length
      IMPORTING
                i_name         TYPE string
                i_value        TYPE string
                i_max_length   TYPE i
      RETURNING VALUE(r_error) TYPE string.

    METHODS _convert_language
      IMPORTING
                i_language        TYPE string
      RETURNING VALUE(r_language) TYPE spras.

    METHODS _set_bad_request
      IMPORTING
        i_o_response TYPE REF TO if_http_response
        i_reason     TYPE string.

    METHODS _set_response
      IMPORTING
        i_o_response TYPE REF TO if_http_response
        i_response   TYPE string.

ENDCLASS.



CLASS ycl_aai_rest_transaction_mcp IMPLEMENTATION.

  METHOD yif_aai_rest_resource~create.

    DATA l_screen_number TYPE n LENGTH 4.

    DATA(l_action) = me->_get_action( i_o_request ).

    IF l_action IS NOT INITIAL.

      me->_set_bad_request( i_o_response = i_o_response
                            i_reason     = |Unknown action { l_action }| ).

      RETURN.

    ENDIF.

    DATA(ls_request) = me->_get_payload( i_o_request ).

    IF ls_request IS INITIAL.

      me->_set_bad_request( i_o_response = i_o_response
                            i_reason     = `Empty or invalid payload received` ).

      RETURN.

    ENDIF.

    DATA(l_response) = me->_check_lengths( ls_request ).

    IF l_response IS INITIAL AND ls_request-screen_number IS NOT INITIAL.

      IF matches( val = ls_request-screen_number regex = '[0-9]{1,4}' ).
        l_screen_number = ls_request-screen_number.
      ENDIF.

      IF l_screen_number IS INITIAL.
        l_response = |The screen number { ls_request-screen_number } is invalid. Use a number from 1 to 9999.|.
      ENDIF.

    ENDIF.

    IF l_response IS INITIAL.

      IF l_screen_number IS NOT INITIAL.

        l_response = NEW ycl_aai_fc_transaction_tools( )->create_dialog_transaction( i_transaction_code  = CONV #( ls_request-transaction_code )
                                                                                     i_short_description = CONV #( ls_request-short_description )
                                                                                     i_program           = CONV #( ls_request-program )
                                                                                     i_screen_number     = l_screen_number
                                                                                     i_package           = CONV #( ls_request-package )
                                                                                     i_transport_request = CONV #( ls_request-transport_request ) ).

      ELSE.

        l_response = NEW ycl_aai_fc_transaction_tools( )->create_report_transaction( i_transaction_code  = CONV #( ls_request-transaction_code )
                                                                                     i_short_description = CONV #( ls_request-short_description )
                                                                                     i_program           = CONV #( ls_request-program )
                                                                                     i_package           = CONV #( ls_request-package )
                                                                                     i_transport_request = CONV #( ls_request-transport_request ) ).

      ENDIF.

    ENDIF.

    me->_set_response( i_o_response = i_o_response
                       i_response   = l_response ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~read.

    DATA(l_action) = me->_get_action( i_o_request ).

    IF l_action IS NOT INITIAL AND l_action <> 'GET_TRANSLATION'.

      me->_set_bad_request( i_o_response = i_o_response
                            i_reason     = |Unknown action { l_action }| ).

      RETURN.

    ENDIF.

    DATA(ls_request) = me->_get_form_fields( i_o_request ).

    DATA(l_response) = me->_check_lengths( ls_request ).

    IF l_response IS INITIAL.

      IF l_action = 'GET_TRANSLATION'.

        DATA(l_language) = me->_convert_language( ls_request-language ).

        IF l_language IS INITIAL.

          l_response = |The language { ls_request-language } is unknown. Use the two-letter ISO code, e.g. EN.|.

        ELSE.

          l_response = NEW ycl_aai_fc_transaction_tools( )->get_translation( i_transaction_code = CONV #( ls_request-transaction_code )
                                                                             i_language         = l_language ).

        ENDIF.

      ELSEIF ls_request-package IS INITIAL.

        l_response = NEW ycl_aai_fc_transaction_tools( )->read( i_transaction_code = CONV #( ls_request-transaction_code ) ).

      ELSE.

        l_response = NEW ycl_aai_fc_transaction_tools( )->search( i_package           = CONV #( ls_request-package )
                                                                  i_transaction_code  = CONV #( ls_request-transaction_code )
                                                                  i_short_description = CONV #( ls_request-short_description ) ).

      ENDIF.

    ENDIF.

    me->_set_response( i_o_response = i_o_response
                       i_response   = l_response ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~update.

    DATA(l_action) = me->_get_action( i_o_request ).

    IF l_action <> 'SET_TRANSLATION'.

      me->_set_bad_request( i_o_response = i_o_response
                            i_reason     = COND #( WHEN l_action IS INITIAL
                                                   THEN `Empty action received`
                                                   ELSE |Unknown action { l_action }| ) ).

      RETURN.

    ENDIF.

    DATA(ls_request) = me->_get_payload( i_o_request ).

    IF ls_request IS INITIAL.

      me->_set_bad_request( i_o_response = i_o_response
                            i_reason     = `Empty or invalid payload received` ).

      RETURN.

    ENDIF.

    DATA(l_response) = me->_check_lengths( ls_request ).

    IF l_response IS INITIAL.

      DATA(l_language) = me->_convert_language( ls_request-language ).

      IF l_language IS INITIAL.
        l_response = |The language { ls_request-language } is unknown. Use the two-letter ISO code, e.g. EN.|.
      ENDIF.

    ENDIF.

    IF l_response IS INITIAL.

      l_response = NEW ycl_aai_fc_transaction_tools( )->set_translation( i_transaction_code  = CONV #( ls_request-transaction_code )
                                                                         i_short_description = CONV #( ls_request-short_description )
                                                                         i_transport_request = CONV #( ls_request-transport_request )
                                                                         i_language          = l_language ).

    ENDIF.

    me->_set_response( i_o_response = i_o_response
                       i_response   = l_response ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~delete.

    DATA(l_action) = me->_get_action( i_o_request ).

    IF l_action IS NOT INITIAL.

      me->_set_bad_request( i_o_response = i_o_response
                            i_reason     = |Unknown action { l_action }| ).

      RETURN.

    ENDIF.

    DATA(ls_request) = me->_get_form_fields( i_o_request ).

    DATA(l_response) = me->_check_lengths( ls_request ).

    IF l_response IS INITIAL.

      l_response = NEW ycl_aai_fc_transaction_tools( )->delete( i_transaction_code  = CONV #( ls_request-transaction_code )
                                                                i_transport_request = CONV #( ls_request-transport_request ) ).

    ENDIF.

    me->_set_response( i_o_response = i_o_response
                       i_response   = l_response ).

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

  METHOD _get_payload.

    CLEAR r_s_request.

    DATA(l_body) = i_o_request->get_cdata( ).

    /ui2/cl_json=>deserialize(
      EXPORTING
        json        = l_body
        pretty_name = /ui2/cl_json=>pretty_mode-camel_case
      CHANGING
        data        = r_s_request
    ).

    me->_normalize( CHANGING ch_s_request = r_s_request ).

  ENDMETHOD.

  METHOD _get_form_fields.

    CLEAR r_s_request.

    r_s_request-transaction_code = i_o_request->get_form_field( name = 'transaction_code' ).
    r_s_request-package = i_o_request->get_form_field( name = 'package' ).
    r_s_request-short_description = i_o_request->get_form_field( name = 'description' ).
    r_s_request-language = i_o_request->get_form_field( name = 'language' ).
    r_s_request-transport_request = i_o_request->get_form_field( name = 'transport_request' ).

    me->_normalize( CHANGING ch_s_request = r_s_request ).

  ENDMETHOD.

  METHOD _normalize.

    ch_s_request-transaction_code = to_upper( condense( ch_s_request-transaction_code ) ).
    ch_s_request-short_description = condense( val = ch_s_request-short_description del = ` ` from = `` ).
    ch_s_request-program = to_upper( condense( ch_s_request-program ) ).
    ch_s_request-screen_number = condense( ch_s_request-screen_number ).
    ch_s_request-package = to_upper( condense( ch_s_request-package ) ).
    ch_s_request-language = to_upper( condense( ch_s_request-language ) ).
    ch_s_request-transport_request = to_upper( condense( ch_s_request-transport_request ) ).

  ENDMETHOD.

  METHOD _check_lengths.

    r_error = me->_check_length( i_name       = `transaction code`
                                 i_value      = i_s_request-transaction_code
                                 i_max_length = mc_max_length_transaction ).

    IF r_error IS INITIAL.
      r_error = me->_check_length( i_name       = `description`
                                   i_value      = i_s_request-short_description
                                   i_max_length = mc_max_length_description ).
    ENDIF.

    IF r_error IS INITIAL.
      r_error = me->_check_length( i_name       = `program name`
                                   i_value      = i_s_request-program
                                   i_max_length = mc_max_length_program ).
    ENDIF.

    IF r_error IS INITIAL.
      r_error = me->_check_length( i_name       = `package name`
                                   i_value      = i_s_request-package
                                   i_max_length = mc_max_length_package ).
    ENDIF.

    IF r_error IS INITIAL.
      r_error = me->_check_length( i_name       = `transport request`
                                   i_value      = i_s_request-transport_request
                                   i_max_length = mc_max_length_request ).
    ENDIF.

  ENDMETHOD.

  METHOD _check_length.

    CLEAR r_error.

    IF strlen( i_value ) > i_max_length.
      r_error = |The { i_name } { i_value } is too long ({ strlen( i_value ) } characters). Maximum: { i_max_length } characters.|.
    ENDIF.

  ENDMETHOD.

  METHOD _convert_language.

    CLEAR r_language.

    "Only ISO codes. The internal language keys are case-sensitive, e.g. I is Italian and i is Indonesian
    IF strlen( i_language ) <> 2.
      RETURN.
    ENDIF.

    CALL FUNCTION 'CONVERSION_EXIT_ISOLA_INPUT'
      EXPORTING
        input            = i_language
      IMPORTING
        output           = r_language
      EXCEPTIONS
        unknown_language = 1
        OTHERS           = 2.

    IF sy-subrc <> 0.
      CLEAR r_language.
    ENDIF.

  ENDMETHOD.

  METHOD _set_bad_request.

    i_o_response->set_status(
      EXPORTING
        code   = '400'
        reason = i_reason
    ).

  ENDMETHOD.

  METHOD _set_response.

    i_o_response->set_content_type( content_type = 'text/plain' ).

    i_o_response->set_cdata(
      EXPORTING
        data = i_response
    ).

  ENDMETHOD.

ENDCLASS.

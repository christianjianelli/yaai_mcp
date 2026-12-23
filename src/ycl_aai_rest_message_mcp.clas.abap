CLASS ycl_aai_rest_message_mcp DEFINITION INHERITING FROM ycl_aai_rest_base
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    "Message class, number and text are strings, so that invalid values are refused instead of truncated
    TYPES: BEGIN OF ty_request_create_s,
             message_class     TYPE string,
             message_number    TYPE string,
             message_text      TYPE string,
             transport_request TYPE yde_aai_fc_transport_request,
           END OF ty_request_create_s,

           BEGIN OF ty_request_update_s,
             message_class     TYPE string,
             message_number    TYPE string,
             message_text      TYPE string,
             language          TYPE string,
             transport_request TYPE yde_aai_fc_transport_request,
           END OF ty_request_update_s.

    METHODS yif_aai_rest_resource~create REDEFINITION.

    METHODS yif_aai_rest_resource~read REDEFINITION.

    METHODS yif_aai_rest_resource~update REDEFINITION.

    METHODS yif_aai_rest_resource~delete REDEFINITION.

  PROTECTED SECTION.

  PRIVATE SECTION.

    CONSTANTS: mc_max_length_class TYPE i VALUE 20,
               mc_max_length_text  TYPE i VALUE 73.

    METHODS _get_action
      IMPORTING
                i_o_request     TYPE REF TO if_http_request
      RETURNING VALUE(r_action) TYPE string.

    METHODS _set_bad_request
      IMPORTING
        i_o_response TYPE REF TO if_http_response
        i_reason     TYPE string.

    METHODS _set_response
      IMPORTING
        i_o_response TYPE REF TO if_http_response
        i_response   TYPE string.

    METHODS _check_input
      IMPORTING
                i_message_class  TYPE string
                i_message_number TYPE string
                i_message_text   TYPE string OPTIONAL
      RETURNING VALUE(r_error)   TYPE string.

    METHODS _convert_language
      IMPORTING
                i_language        TYPE string
      RETURNING VALUE(r_language) TYPE spras.

ENDCLASS.



CLASS ycl_aai_rest_message_mcp IMPLEMENTATION.

  METHOD yif_aai_rest_resource~create.

    DATA ls_request TYPE ty_request_create_s.

    DATA(l_body) = i_o_request->get_cdata( ).

    /ui2/cl_json=>deserialize(
      EXPORTING
        json        = l_body
        pretty_name = /ui2/cl_json=>pretty_mode-camel_case
      CHANGING
        data        = ls_request
    ).

    IF ls_request IS INITIAL.

      me->_set_bad_request( i_o_response = i_o_response
                            i_reason     = `Empty or invalid payload received` ).

      RETURN.

    ENDIF.

    ls_request-message_class = to_upper( condense( ls_request-message_class ) ).
    ls_request-message_number = condense( ls_request-message_number ).

    "If the number was not sent, the next free one is used
    DATA(l_use_next_number) = xsdbool( ls_request-message_number IS INITIAL ).

    DATA(l_response) = me->_check_input( i_message_class  = ls_request-message_class
                                         i_message_number = COND #( WHEN l_use_next_number = abap_true
                                                                    THEN `0`
                                                                    ELSE ls_request-message_number )
                                         i_message_text   = ls_request-message_text ).

    IF l_response IS INITIAL.

      l_response = NEW ycl_aai_fc_message_class_tools( )->create_message( i_message_class     = CONV #( ls_request-message_class )
                                                                          i_message_number    = CONV #( ls_request-message_number )
                                                                          i_use_next_number   = l_use_next_number
                                                                          i_message_text      = CONV #( ls_request-message_text )
                                                                          i_transport_request = ls_request-transport_request ).

    ENDIF.

    me->_set_response( i_o_response = i_o_response
                       i_response   = l_response ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~read.

    DATA l_spras TYPE spras.

    DATA(l_action) = me->_get_action( i_o_request ).

    IF l_action IS NOT INITIAL.

      me->_set_bad_request( i_o_response = i_o_response
                            i_reason     = |Unknown action { l_action }| ).

      RETURN.

    ENDIF.

    DATA(l_message_class) = to_upper( condense( i_o_request->get_form_field( name = 'message_class' ) ) ).

    DATA(l_message_number) = condense( i_o_request->get_form_field( name = 'message_number' ) ).

    DATA(l_language) = condense( i_o_request->get_form_field( name = 'language' ) ).

    DATA(l_response) = me->_check_input( i_message_class  = l_message_class
                                         i_message_number = l_message_number ).

    IF l_response IS INITIAL AND l_language IS NOT INITIAL.

      l_spras = me->_convert_language( l_language ).

      IF l_spras IS INITIAL.
        l_response = |The language { l_language } is unknown. Use the two-letter ISO code, e.g. EN.|.
      ENDIF.

    ENDIF.

    IF l_response IS INITIAL.

      "Without language, the original language is used
      l_response = NEW ycl_aai_fc_message_class_tools( )->read_message( i_message_class  = CONV #( l_message_class )
                                                                        i_message_number = CONV #( l_message_number )
                                                                        i_language       = l_spras ).

    ENDIF.

    me->_set_response( i_o_response = i_o_response
                       i_response   = l_response ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~update.

    DATA ls_request TYPE ty_request_update_s.

    DATA l_spras TYPE spras.

    DATA(l_action) = me->_get_action( i_o_request ).

    IF l_action IS NOT INITIAL AND l_action <> 'SET_TRANSLATION'.

      me->_set_bad_request( i_o_response = i_o_response
                            i_reason     = |Unknown action { l_action }| ).

      RETURN.

    ENDIF.

    DATA(l_body) = i_o_request->get_cdata( ).

    /ui2/cl_json=>deserialize(
      EXPORTING
        json        = l_body
        pretty_name = /ui2/cl_json=>pretty_mode-camel_case
      CHANGING
        data        = ls_request
    ).

    IF ls_request IS INITIAL.

      me->_set_bad_request( i_o_response = i_o_response
                            i_reason     = `Empty or invalid payload received` ).

      RETURN.

    ENDIF.

    ls_request-message_class = to_upper( condense( ls_request-message_class ) ).
    ls_request-message_number = condense( ls_request-message_number ).
    ls_request-language = condense( ls_request-language ).

    DATA(l_response) = me->_check_input( i_message_class  = ls_request-message_class
                                         i_message_number = ls_request-message_number
                                         i_message_text   = ls_request-message_text ).

    IF l_response IS INITIAL AND ( l_action = 'SET_TRANSLATION' OR ls_request-language IS NOT INITIAL ).

      l_spras = me->_convert_language( ls_request-language ).

      IF l_spras IS INITIAL.
        l_response = |The language { ls_request-language } is unknown. Use the two-letter ISO code, e.g. EN.|.
      ENDIF.

    ENDIF.

    IF l_response IS NOT INITIAL.

      me->_set_response( i_o_response = i_o_response
                         i_response   = l_response ).

      RETURN.

    ENDIF.

    DATA(l_translate) = xsdbool( l_action = 'SET_TRANSLATION' ).

    "Older clients send translations without action. In this case, the original language means an update
    IF l_translate = abap_false AND l_spras IS NOT INITIAL.

      SELECT SINGLE masterlang
        FROM t100a
        WHERE arbgb = @ls_request-message_class
        INTO @DATA(l_original_language).

      l_translate = xsdbool( l_spras <> l_original_language ).

    ENDIF.

    IF l_translate = abap_true.

      l_response = NEW ycl_aai_fc_message_class_tools( )->set_translation( i_message_class     = CONV #( ls_request-message_class )
                                                                           i_message_number    = CONV #( ls_request-message_number )
                                                                           i_transport_request = ls_request-transport_request
                                                                           i_language          = l_spras
                                                                           i_message_text      = CONV #( ls_request-message_text ) ).

    ELSE.

      l_response = NEW ycl_aai_fc_message_class_tools( )->update_message( i_message_class     = CONV #( ls_request-message_class )
                                                                          i_message_number    = CONV #( ls_request-message_number )
                                                                          i_message_text      = CONV #( ls_request-message_text )
                                                                          i_transport_request = ls_request-transport_request ).

    ENDIF.

    me->_set_response( i_o_response = i_o_response
                       i_response   = l_response ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~delete.

    DATA(l_message_class) = to_upper( condense( i_o_request->get_form_field( name = 'message_class' ) ) ).

    DATA(l_message_number) = condense( i_o_request->get_form_field( name = 'message_number' ) ).

    DATA(l_transport_request) = to_upper( condense( i_o_request->get_form_field( name = 'transport_request' ) ) ).

    DATA(l_response) = me->_check_input( i_message_class  = l_message_class
                                         i_message_number = l_message_number ).

    IF l_response IS INITIAL.

      l_response = NEW ycl_aai_fc_message_class_tools( )->delete_message( i_message_class     = CONV #( l_message_class )
                                                                          i_message_number    = CONV #( l_message_number )
                                                                          i_transport_request = CONV #( l_transport_request ) ).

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

  METHOD _check_input.

    CLEAR r_error.

    IF strlen( i_message_class ) > mc_max_length_class.
      r_error = |The message class name { i_message_class } is too long. Maximum: { mc_max_length_class } characters.|.
      RETURN.
    ENDIF.

    IF NOT matches( val = i_message_number regex = '[0-9]{1,3}' ).
      r_error = |Invalid message number { i_message_number }. Expected: 000 to 999.|.
      RETURN.
    ENDIF.

    IF strlen( i_message_text ) > mc_max_length_text.
      r_error = |The message text is too long ({ strlen( i_message_text ) } characters). Maximum: { mc_max_length_text } characters.|.
    ENDIF.

  ENDMETHOD.

  METHOD _convert_language.

    CLEAR r_language.

    IF i_language IS INITIAL.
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

ENDCLASS.

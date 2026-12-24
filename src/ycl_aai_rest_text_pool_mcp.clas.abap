CLASS ycl_aai_rest_text_pool_mcp DEFINITION INHERITING FROM ycl_aai_rest_base
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    "Program, keys and texts are strings, so that invalid values are refused instead of truncated
    TYPES: BEGIN OF ty_text_element_s,
             key  TYPE string,
             text TYPE string,
           END OF ty_text_element_s,

           ty_text_element_t TYPE STANDARD TABLE OF ty_text_element_s WITH DEFAULT KEY,

           BEGIN OF ty_request_s,
             program           TYPE string,
             language          TYPE string,
             transport_request TYPE yde_aai_fc_transport_request,
             text_elements     TYPE ty_text_element_t,
           END OF ty_request_s.

    METHODS yif_aai_rest_resource~create REDEFINITION.

    METHODS yif_aai_rest_resource~read REDEFINITION.

    METHODS yif_aai_rest_resource~update REDEFINITION.

  PROTECTED SECTION.

  PRIVATE SECTION.

    CONSTANTS: mc_max_length_program TYPE i VALUE 40,
               mc_max_length_key     TYPE i VALUE 8,
               mc_max_length_text    TYPE i VALUE 132.

    METHODS _get_action
      IMPORTING
                i_o_request     TYPE REF TO if_http_request
      RETURNING VALUE(r_action) TYPE string.

    METHODS _get_payload
      IMPORTING
                i_o_request        TYPE REF TO if_http_request
      RETURNING VALUE(r_s_request) TYPE ty_request_s.

    METHODS _set_bad_request
      IMPORTING
        i_o_response TYPE REF TO if_http_response
        i_reason     TYPE string.

    METHODS _set_response
      IMPORTING
        i_o_response TYPE REF TO if_http_response
        i_response   TYPE string.

    METHODS _check_program
      IMPORTING
                i_program      TYPE string
      RETURNING VALUE(r_error) TYPE string.

    METHODS _convert_text_elements
      IMPORTING
        i_t_text_elements TYPE ty_text_element_t
      EXPORTING
        e_t_text_elements TYPE yyt_aai_fc_text_pool
        e_error           TYPE string.

    METHODS _convert_language
      IMPORTING
                i_language        TYPE string
      RETURNING VALUE(r_language) TYPE spras.

ENDCLASS.



CLASS ycl_aai_rest_text_pool_mcp IMPLEMENTATION.

  METHOD yif_aai_rest_resource~create.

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

    DATA(l_response) = me->_check_program( ls_request-program ).

    IF l_response IS INITIAL.

      me->_convert_text_elements(
        EXPORTING
          i_t_text_elements = ls_request-text_elements
        IMPORTING
          e_t_text_elements = DATA(lt_text_elements)
          e_error           = l_response
      ).

    ENDIF.

    IF l_response IS INITIAL.

      l_response = NEW ycl_aai_fc_text_pool_tools( )->create( i_program_name      = CONV #( ls_request-program )
                                                              i_transport_request = ls_request-transport_request
                                                              i_t_text_elements   = lt_text_elements ).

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

    DATA(l_program) = to_upper( condense( i_o_request->get_form_field( name = 'program' ) ) ).

    DATA(l_language) = condense( i_o_request->get_form_field( name = 'language' ) ).

    DATA(l_response) = me->_check_program( l_program ).

    IF l_response IS INITIAL AND l_language IS NOT INITIAL.

      l_spras = me->_convert_language( l_language ).

      IF l_spras IS INITIAL.
        l_response = |The language { l_language } is unknown. Use the two-letter ISO code, e.g. EN.|.
      ENDIF.

    ENDIF.

    IF l_response IS INITIAL.

      "Without language, the original language is used
      l_response = NEW ycl_aai_fc_text_pool_tools( )->read( i_program_name = CONV #( l_program )
                                                            i_language     = l_spras ).

    ENDIF.

    me->_set_response( i_o_response = i_o_response
                       i_response   = l_response ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~update.

    DATA l_spras TYPE spras.

    DATA(l_action) = me->_get_action( i_o_request ).

    IF l_action IS NOT INITIAL AND l_action <> 'SET_TRANSLATION'.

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

    DATA(l_response) = me->_check_program( ls_request-program ).

    IF l_response IS INITIAL.

      me->_convert_text_elements(
        EXPORTING
          i_t_text_elements = ls_request-text_elements
        IMPORTING
          e_t_text_elements = DATA(lt_text_elements)
          e_error           = l_response
      ).

    ENDIF.

    IF l_response IS INITIAL AND ( l_action = 'SET_TRANSLATION' OR ls_request-language IS NOT INITIAL ).

      l_spras = me->_convert_language( ls_request-language ).

      IF l_spras IS INITIAL.
        l_response = |The language { ls_request-language } is unknown. Use the two-letter ISO code, e.g. EN.|.
      ENDIF.

    ENDIF.

    IF l_response IS INITIAL.

      IF l_action = 'SET_TRANSLATION'.

        l_response = NEW ycl_aai_fc_text_pool_tools( )->translate( i_program_name      = CONV #( ls_request-program )
                                                                   i_language          = l_spras
                                                                   i_transport_request = ls_request-transport_request
                                                                   i_t_text_elements   = lt_text_elements ).

      ELSE.

        l_response = NEW ycl_aai_fc_text_pool_tools( )->update( i_program_name      = CONV #( ls_request-program )
                                                                i_language          = l_spras
                                                                i_transport_request = ls_request-transport_request
                                                                i_t_text_elements   = lt_text_elements ).

      ENDIF.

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

    r_s_request-program = to_upper( condense( r_s_request-program ) ).
    r_s_request-language = condense( r_s_request-language ).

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

  METHOD _check_program.

    CLEAR r_error.

    IF i_program IS INITIAL.
      r_error = |The program name is missing.|.
    ELSEIF strlen( i_program ) > mc_max_length_program.
      r_error = |The program name { i_program } is too long. Maximum: { mc_max_length_program } characters.|.
    ENDIF.

  ENDMETHOD.

  METHOD _convert_text_elements.

    CLEAR: e_t_text_elements, e_error.

    LOOP AT i_t_text_elements ASSIGNING FIELD-SYMBOL(<ls_text_element>).

      DATA(l_key) = to_upper( condense( <ls_text_element>-key ) ).

      IF strlen( l_key ) > mc_max_length_key.
        e_error = |Nothing was changed. The key { l_key } is too long. Maximum: { mc_max_length_key } characters.|.
        RETURN.
      ENDIF.

      IF strlen( <ls_text_element>-text ) > mc_max_length_text.
        e_error = |Nothing was changed. The text of { l_key } is too long ({ strlen( <ls_text_element>-text ) } characters). Maximum: { mc_max_length_text } characters.|.
        RETURN.
      ENDIF.

      APPEND VALUE #( key  = l_key
                      text = <ls_text_element>-text ) TO e_t_text_elements.

    ENDLOOP.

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


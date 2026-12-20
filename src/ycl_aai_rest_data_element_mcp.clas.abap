CLASS ycl_aai_rest_data_element_mcp DEFINITION INHERITING FROM ycl_aai_rest_base
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    METHODS yif_aai_rest_resource~read REDEFINITION.

    METHODS yif_aai_rest_resource~create REDEFINITION.

    METHODS yif_aai_rest_resource~update REDEFINITION.

    METHODS yif_aai_rest_resource~delete REDEFINITION.

    TYPES: BEGIN OF ty_request_create_s,
             name              TYPE yde_aai_fc_data_element,
             short_description TYPE as4text,
             domain_name       TYPE yde_aai_fc_domain,
             data_type         TYPE yde_aai_fc_data_type,
             length            TYPE yde_aai_fc_length,
             decimals          TYPE yde_aai_fc_decimals,
             label_short       TYPE scrtext_s,
             label_medium      TYPE scrtext_m,
             label_long        TYPE scrtext_l,
             label_heading     TYPE reptext,
             transport_request TYPE yde_aai_fc_transport_request,
             package           TYPE packname,
           END OF ty_request_create_s,

           BEGIN OF ty_request_update_s,
             name              TYPE yde_aai_fc_data_element,
             short_description TYPE as4text,
             domain_name       TYPE yde_aai_fc_domain,
             data_type         TYPE yde_aai_fc_data_type,
             length            TYPE yde_aai_fc_length,
             decimals          TYPE yde_aai_fc_decimals,
             label_short       TYPE scrtext_s,
             label_medium      TYPE scrtext_m,
             label_long        TYPE scrtext_l,
             label_heading     TYPE reptext,
             transport_request TYPE yde_aai_fc_transport_request,
           END OF ty_request_update_s,

           BEGIN OF ty_request_translation_s,
             name              TYPE yde_aai_fc_data_element,
             language          TYPE string,
             short_description TYPE as4text,
             label_short       TYPE scrtext_s,
             label_medium      TYPE scrtext_m,
             label_long        TYPE scrtext_l,
             label_heading     TYPE reptext,
             transport_request TYPE yde_aai_fc_transport_request,
           END OF ty_request_translation_s.

  PROTECTED SECTION.

  PRIVATE SECTION.

    METHODS _get_action
      IMPORTING
                i_o_request     TYPE REF TO if_http_request
      RETURNING VALUE(r_action) TYPE string.

    METHODS _set_bad_request
      IMPORTING
        i_o_response TYPE REF TO if_http_response
        i_reason     TYPE string.

    METHODS _is_sent
      IMPORTING
                i_r_payload   TYPE REF TO data
                i_name        TYPE string
      RETURNING VALUE(r_sent) TYPE abap_bool.

    METHODS _convert_language
      IMPORTING
                i_language        TYPE string
      RETURNING VALUE(r_language) TYPE spras.

ENDCLASS.



CLASS ycl_aai_rest_data_element_mcp IMPLEMENTATION.

  METHOD yif_aai_rest_resource~read.

    DATA l_response TYPE string.

    DATA(l_action) = me->_get_action( i_o_request ).

    DATA(l_name) = to_upper( condense( i_o_request->get_form_field( name = 'name' ) ) ).

    DATA(l_package) = to_upper( condense( i_o_request->get_form_field( name = 'package' ) ) ).

    DATA(l_description) = i_o_request->get_form_field( name = 'description' ).

    DATA(l_language) = i_o_request->get_form_field( name = 'language' ).

    CASE l_action.

      WHEN space.

        IF l_package IS INITIAL.

          l_response = NEW ycl_aai_fc_data_element_tools( )->read( i_data_element_name = CONV #( l_name ) ).

        ELSE.

          l_response = NEW ycl_aai_fc_data_element_tools( )->search( i_package = CONV #( l_package )
                                                               i_data_element_name = CONV #( l_name )
                                                               i_short_description = CONV #( l_description ) ).

        ENDIF.

      WHEN 'ACTIVATE'.

        l_response = NEW ycl_aai_fc_data_element_tools( )->activate( i_data_element_name = CONV #( l_name ) ).

      WHEN 'GET_TRANSLATION'.

        DATA(l_spras) = me->_convert_language( l_language ).

        IF l_spras IS INITIAL.
          l_response = |The language { l_language } is unknown. Use the two-letter ISO code, e.g. EN.|.
        ELSE.
          l_response = NEW ycl_aai_fc_data_element_tools( )->get_translation( i_data_element_name = CONV #( l_name )
                                                                        i_language    = l_spras ).
        ENDIF.

      WHEN OTHERS.

        me->_set_bad_request( i_o_response = i_o_response
                              i_reason     = |Unknown action { l_action }| ).

        RETURN.

    ENDCASE.

    i_o_response->set_content_type( content_type = 'text/plain' ).

    i_o_response->set_cdata(
      EXPORTING
        data = l_response
    ).

  ENDMETHOD.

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

    DATA(l_response) = NEW ycl_aai_fc_data_element_tools( )->create(
      EXPORTING
        i_data_element_name = ls_request-name
        i_short_description = ls_request-short_description
        i_domain_name       = ls_request-domain_name
        i_data_type         = ls_request-data_type
        i_length            = ls_request-length
        i_decimals          = ls_request-decimals
        i_label_short       = ls_request-label_short
        i_label_medium      = ls_request-label_medium
        i_label_long        = ls_request-label_long
        i_label_heading     = ls_request-label_heading
        i_transport_request = ls_request-transport_request
        i_package           = ls_request-package
    ).

    i_o_response->set_content_type( content_type = 'text/plain' ).

    i_o_response->set_cdata(
      EXPORTING
        data = l_response
    ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~update.

    DATA: ls_request_update      TYPE ty_request_update_s,
          ls_request_translation TYPE ty_request_translation_s.

    DATA lr_payload TYPE REF TO data.

    DATA l_response TYPE string.

    DATA(l_action) = me->_get_action( i_o_request ).

    DATA(l_body) = i_o_request->get_cdata( ).

    CASE l_action.

      WHEN space.

        /ui2/cl_json=>deserialize(
          EXPORTING
            json        = l_body
            pretty_name = /ui2/cl_json=>pretty_mode-camel_case
          CHANGING
            data        = ls_request_update
        ).

        IF ls_request_update IS INITIAL.

          me->_set_bad_request( i_o_response = i_o_response
                                i_reason     = `Empty or invalid payload received` ).

          RETURN.

        ENDIF.

        "The generic structure contains only the fields that were sent. The other ones are kept unchanged
        /ui2/cl_json=>deserialize(
          EXPORTING
            json        = l_body
            pretty_name = /ui2/cl_json=>pretty_mode-camel_case
          CHANGING
            data        = lr_payload
        ).

        l_response = NEW ycl_aai_fc_data_element_tools( )->change(
          VALUE #( data_element_name = ls_request_update-name
                   transport_request = ls_request_update-transport_request
                   short_description = ls_request_update-short_description
                   domain_name       = ls_request_update-domain_name
                   data_type         = ls_request_update-data_type
                   length            = ls_request_update-length
                   decimals          = ls_request_update-decimals
                   label_short       = ls_request_update-label_short
                   label_medium      = ls_request_update-label_medium
                   label_long        = ls_request_update-label_long
                   label_heading     = ls_request_update-label_heading
                   change_length     = me->_is_sent( i_r_payload = lr_payload i_name = `LENGTH` )
                   change_decimals   = me->_is_sent( i_r_payload = lr_payload i_name = `DECIMALS` ) ) ).

      WHEN 'SET_TRANSLATION'.

        /ui2/cl_json=>deserialize(
          EXPORTING
            json        = l_body
            pretty_name = /ui2/cl_json=>pretty_mode-camel_case
          CHANGING
            data        = ls_request_translation
        ).

        IF ls_request_translation IS INITIAL.

          me->_set_bad_request( i_o_response = i_o_response
                                i_reason     = `Empty or invalid payload received` ).

          RETURN.

        ENDIF.

        DATA(l_spras) = me->_convert_language( ls_request_translation-language ).

        IF l_spras IS INITIAL.
          l_response = |The language { ls_request_translation-language } is unknown. Use the two-letter ISO code, e.g. EN.|.
        ELSE.
          l_response = NEW ycl_aai_fc_data_element_tools( )->set_translation(
            i_data_element_name = ls_request_translation-name
            i_transport_request = ls_request_translation-transport_request
            i_language          = l_spras
            i_short_description = ls_request_translation-short_description
            i_label_short       = ls_request_translation-label_short
            i_label_medium      = ls_request_translation-label_medium
            i_label_long        = ls_request_translation-label_long
            i_label_heading     = ls_request_translation-label_heading ).
        ENDIF.

      WHEN OTHERS.

        me->_set_bad_request( i_o_response = i_o_response
                              i_reason     = |Unknown action { l_action }| ).

        RETURN.

    ENDCASE.

    i_o_response->set_content_type( content_type = 'text/plain' ).

    i_o_response->set_cdata(
      EXPORTING
        data = l_response
    ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~delete.

    DATA(l_name) = to_upper( condense( i_o_request->get_form_field( name = 'name' ) ) ).

    DATA(l_transport_request) = to_upper( condense( i_o_request->get_form_field( name = 'transport_request' ) ) ).

    DATA(l_response) = NEW ycl_aai_fc_data_element_tools( )->delete( i_data_element_name = CONV #( l_name )
                                                               i_transport_request = CONV #( l_transport_request ) ).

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

  METHOD _set_bad_request.

    i_o_response->set_status(
      EXPORTING
        code   = '400'
        reason = i_reason
    ).

  ENDMETHOD.

  METHOD _is_sent.

    FIELD-SYMBOLS: <ls_payload> TYPE any,
                   <l_value>    TYPE any.

    r_sent = abap_false.

    IF i_r_payload IS NOT BOUND.
      RETURN.
    ENDIF.

    ASSIGN i_r_payload->* TO <ls_payload>.

    ASSIGN COMPONENT i_name OF STRUCTURE <ls_payload> TO <l_value>.

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    "The components are references. They are initial if the value is null
    r_sent = xsdbool( <l_value> IS NOT INITIAL ).

  ENDMETHOD.

  METHOD _convert_language.

    CLEAR r_language.

    DATA(l_language) = condense( i_language ).

    IF l_language IS INITIAL.
      RETURN.
    ENDIF.

    CALL FUNCTION 'CONVERSION_EXIT_ISOLA_INPUT'
      EXPORTING
        input            = l_language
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

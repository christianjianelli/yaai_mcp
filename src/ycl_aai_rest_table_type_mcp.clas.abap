CLASS ycl_aai_rest_table_type_mcp DEFINITION INHERITING FROM ycl_aai_rest_base
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    TYPES: BEGIN OF ty_request_create_s,
             name              TYPE yde_aai_fc_structure,
             short_description TYPE as4text,
             rowtype           TYPE dd40v-rowtype,
             access_mode       TYPE dd40v-accessmode,
             keydef            TYPE dd40v-keydef,
             keykind           TYPE dd40v-keykind,
             transport_request TYPE yde_aai_fc_transport_request,
             package           TYPE packname,
             dd42v_tab         TYPE dd42v_tab,
           END OF ty_request_create_s,

           BEGIN OF ty_request_update_s,
             name              TYPE yde_aai_fc_structure,
             short_description TYPE as4text,
             rowtype           TYPE dd40v-rowtype,
             access_mode       TYPE dd40v-accessmode,
             keydef            TYPE dd40v-keydef,
             keykind           TYPE dd40v-keykind,
             transport_request TYPE yde_aai_fc_transport_request,
             dd42v_tab         TYPE dd42v_tab,
           END OF ty_request_update_s.

    METHODS yif_aai_rest_resource~create REDEFINITION.

    METHODS yif_aai_rest_resource~read REDEFINITION.

    METHODS yif_aai_rest_resource~update REDEFINITION.

    METHODS yif_aai_rest_resource~delete REDEFINITION.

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

ENDCLASS.



CLASS ycl_aai_rest_table_type_mcp IMPLEMENTATION.

  METHOD yif_aai_rest_resource~create.

    DATA ls_request TYPE ty_request_create_s.

    DATA l_response TYPE string.

    DATA(l_body) = i_o_request->get_cdata( ).

    /ui2/cl_json=>deserialize(
      EXPORTING
        json        = l_body
        pretty_name = /ui2/cl_json=>pretty_mode-camel_case
      CHANGING
        data        = ls_request
    ).

    IF ls_request IS INITIAL.

      i_o_response->set_status(
        EXPORTING
          code   = '400'
          reason = 'Empty or invalid payload received'
      ).

      RETURN.

    ENDIF.

    l_response = NEW ycl_aai_fc_table_type_tools( )->create( i_table_type_name   = ls_request-name
                                                             i_short_description = ls_request-short_description
                                                             i_rowtype           = ls_request-rowtype
                                                             i_access_mode       = ls_request-access_mode
                                                             i_keydef            = ls_request-keydef
                                                             i_keykind           = ls_request-keykind
                                                             i_transport_request = ls_request-transport_request
                                                             i_package           = ls_request-package
                                                             i_t_dd42v           = ls_request-dd42v_tab ).

    i_o_response->set_content_type( content_type = 'text/plain' ).

    i_o_response->set_cdata(
      EXPORTING
        data = l_response
    ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~read.

    DATA l_response TYPE string.

    DATA(l_action) = me->_get_action( i_o_request ).

    DATA(l_name) = to_upper( condense( i_o_request->get_form_field( name = 'name' ) ) ).

    DATA(l_package) = to_upper( condense( i_o_request->get_form_field( name = 'package' ) ) ).

    DATA(l_description) = i_o_request->get_form_field( name = 'description' ).

    CASE l_action.

      WHEN space.

        IF l_package IS INITIAL.

          l_response = NEW ycl_aai_fc_table_type_tools( )->read( i_table_type_name = CONV #( l_name ) ).

        ELSE.

          l_response = NEW ycl_aai_fc_table_type_tools( )->search( i_package           = CONV #( l_package )
                                                                   i_table_type_name   = CONV #( l_name )
                                                                   i_short_description = CONV #( l_description ) ).

        ENDIF.

      WHEN 'ACTIVATE'.

        l_response = NEW ycl_aai_fc_table_type_tools( )->activate( i_table_type_name = CONV #( l_name ) ).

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

  METHOD yif_aai_rest_resource~update.

    DATA ls_request TYPE ty_request_update_s.

    DATA l_response TYPE string.

    DATA(l_body) = i_o_request->get_cdata( ).

    /ui2/cl_json=>deserialize(
      EXPORTING
        json        = l_body
        pretty_name = /ui2/cl_json=>pretty_mode-camel_case
      CHANGING
        data        = ls_request
    ).

    IF ls_request IS INITIAL.

      i_o_response->set_status(
        EXPORTING
          code   = '400'
          reason = 'Empty or invalid payload received'
      ).

      RETURN.

    ENDIF.

    l_response = NEW ycl_aai_fc_table_type_tools( )->update( i_table_type_name   = ls_request-name
                                                             i_short_description = ls_request-short_description
                                                             i_rowtype           = ls_request-rowtype
                                                             i_access_mode       = ls_request-access_mode
                                                             i_keydef            = ls_request-keydef
                                                             i_keykind           = ls_request-keykind
                                                             i_transport_request = ls_request-transport_request
                                                             i_t_dd42v           = ls_request-dd42v_tab ).

    i_o_response->set_content_type( content_type = 'text/plain' ).

    i_o_response->set_cdata(
      EXPORTING
        data = l_response
    ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~delete.

    DATA(l_name) = to_upper( condense( i_o_request->get_form_field( name = 'name' ) ) ).

    DATA(l_transport_request) = to_upper( condense( i_o_request->get_form_field( name = 'transport_request' ) ) ).

    DATA(l_response) = NEW ycl_aai_fc_table_type_tools( )->delete( i_table_type_name   = CONV #( l_name )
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

ENDCLASS.

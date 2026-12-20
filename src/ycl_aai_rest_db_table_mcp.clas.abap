CLASS ycl_aai_rest_db_table_mcp DEFINITION INHERITING FROM ycl_aai_rest_base
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    TYPES: BEGIN OF ty_request_create_s,
             name              TYPE yde_aai_fc_database_table,
             short_description TYPE as4text,
             delivery_class    TYPE yde_aai_fc_delivery_class,
             data_class        TYPE yde_aai_fc_data_class,
             size_category     TYPE yde_aai_fc_size_category,
             transport_request TYPE yde_aai_fc_transport_request,
             package           TYPE packname,
             components        TYPE ytt_aai_fc_table_fields,
           END OF ty_request_create_s,

           BEGIN OF ty_request_update_s,
             name              TYPE yde_aai_fc_database_table,
             short_description TYPE as4text,
             delivery_class    TYPE yde_aai_fc_delivery_class,
             data_class        TYPE yde_aai_fc_data_class,
             size_category     TYPE yde_aai_fc_size_category,
             transport_request TYPE yde_aai_fc_transport_request,
             components        TYPE ytt_aai_fc_table_fields_upd,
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



CLASS ycl_aai_rest_db_table_mcp IMPLEMENTATION.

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

    l_response = NEW ycl_aai_fc_table_tools( )->create( i_table_name        = ls_request-name
                                                        i_short_description = ls_request-short_description
                                                        i_delivery_class    = ls_request-delivery_class
                                                        i_data_class        = ls_request-data_class
                                                        i_size_category     = ls_request-size_category
                                                        i_transport_request = ls_request-transport_request
                                                        i_package           = ls_request-package
                                                        i_t_components      = ls_request-components ).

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

          l_response = NEW ycl_aai_fc_table_tools( )->read( i_table_name = CONV #( l_name ) ).

        ELSE.

          l_response = NEW ycl_aai_fc_table_tools( )->search( i_package = CONV #( l_package )
                                                              i_table_name = CONV #( l_name )
                                                              i_short_description = CONV #( l_description ) ).

        ENDIF.

      WHEN 'ACTIVATE'.

        l_response = NEW ycl_aai_fc_table_tools( )->activate( i_table_name = CONV #( l_name ) ).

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

    l_response = NEW ycl_aai_fc_table_tools( )->update( i_table_name        = ls_request-name
                                                        i_short_description = ls_request-short_description
                                                        i_delivery_class    = ls_request-delivery_class
                                                        i_data_class        = ls_request-data_class
                                                        i_size_category     = ls_request-size_category
                                                        i_transport_request = ls_request-transport_request
                                                        i_t_components      = ls_request-components ).

    i_o_response->set_content_type( content_type = 'text/plain' ).

    i_o_response->set_cdata(
      EXPORTING
        data = l_response
    ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~delete.

    DATA(l_name) = to_upper( condense( i_o_request->get_form_field( name = 'name' ) ) ).

    DATA(l_transport_request) = to_upper( condense( i_o_request->get_form_field( name = 'transport_request' ) ) ).

    DATA(l_response) = NEW ycl_aai_fc_table_tools( )->delete( i_table_name = CONV #( l_name )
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

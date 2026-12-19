CLASS ycl_aai_rest_version_mcp DEFINITION INHERITING FROM ycl_aai_rest_base
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    METHODS yif_aai_rest_resource~read REDEFINITION.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ycl_aai_rest_version_mcp IMPLEMENTATION.

  METHOD yif_aai_rest_resource~read.

    DATA lt_path_info TYPE string_table.

    DATA: l_action   TYPE string,
          l_response TYPE string.

    DATA(l_object_type) = i_o_request->get_form_field( name = 'object_type' ).

    DATA(l_object_name) = i_o_request->get_form_field( name = 'object_name' ).

    DATA(l_part) = i_o_request->get_form_field( name = 'part' ).

    DATA(l_version) = i_o_request->get_form_field( name = 'version' ).

    DATA(l_path_info) = i_o_request->get_header_field( name = '~path_info' ).

    SHIFT l_path_info LEFT BY 1 PLACES.

    SPLIT l_path_info AT '/' INTO TABLE lt_path_info.

    IF lines( lt_path_info ) > 1.

      "The second URL parameter is expected to be the action identifier
      l_action = to_upper( lt_path_info[ 2 ] ).

    ENDIF.

    CASE l_action.

      WHEN space.

        l_response = NEW ycl_aai_fc_version_tools( )->list( i_object_type = l_object_type
                                                            i_object_name = l_object_name
                                                            i_part        = l_part ).

      WHEN 'READ'.

        l_response = NEW ycl_aai_fc_version_tools( )->read( i_object_type = l_object_type
                                                            i_object_name = l_object_name
                                                            i_part        = l_part
                                                            i_version     = l_version ).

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

ENDCLASS.


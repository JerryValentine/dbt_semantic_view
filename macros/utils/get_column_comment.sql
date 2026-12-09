
-- Copyright 2025 Snowflake Inc.
-- SPDX-License-Identifier: Apache-2.0
--
-- Licensed under the Apache License, Version 2.0 (the "License");
-- you may not use this file except in compliance with the License.
-- You may obtain a copy of the License at
--
-- http://www.apache.org/licenses/LICENSE-2.0
--
-- Unless required by applicable law or agreed to in writing, software
-- distributed under the License is distributed on an "AS IS" BASIS,
-- WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
-- See the License for the specific language governing permissions and
-- limitations under the License.


{% macro get_model_comment(model_name) %}
  {#-
    Retrieve a model description from dbts graph.

    Args:
      model_name: Name of the documented dbt model.

    Returns:
      SQL-escaped description text, or an empty string
      if no description is available.

    The documentation source does not need to be the same
    physical Snowflake object used by the semantic view.
  -#}

  {%- set ns = namespace(model=none) -%}

  {%- for node in graph.get('nodes', {}).values() -%}
    {%- if node.resource_type == 'model' and node.name == model_name -%}
      {%- set ns.model = node -%}
      {%- break -%}
    {%- endif -%}
  {%- endfor -%}

  {%- if ns.model is not none and ns.model.description -%}
    {{- ns.model.description | replace("'", "''") -}}
  {%- endif -%}

{%- endmacro %}


{% macro get_column_comment(model_name, column_name) %}
  {#-
    Retrieve a column description from a documented dbt model.

    Args:
      model_name: Name of the documented dbt model.
      column_name: Column whose description should be retrieved.

    Returns:
      A Snowflake COMMENT clause if a description exists,
      otherwise an empty string.

    Column matching is case-insensitive.

    Descriptions can come from the base dbt model even when
    the semantic view references a separate Snowflake view.
  -#}

  {%- set ns = namespace(model=none, column=none) -%}

  {# Locate the documented dbt model #}
  {%- for node in graph.get('nodes', {}).values() -%}
    {%- if node.resource_type == 'model' and node.name == model_name -%}
      {%- set ns.model = node -%}
      {%- break -%}
    {%- endif -%}
  {%- endfor -%}

  {# Locate the documented column, ignoring case #}
  {%- if ns.model is not none and ns.model.columns -%}
    {%- for name, column in ns.model.columns.items() -%}
      {%- if name | upper == column_name | upper -%}
        {%- set ns.column = column -%}
        {%- break -%}
      {%- endif -%}
    {%- endfor -%}
  {%- endif -%}

  {# Return an escaped Snowflake COMMENT clause #}
  {%- if ns.column is not none and ns.column.description -%}
    {{- " COMMENT='" ~ (ns.column.description | replace("'", "''")) ~ "'" -}}
  {%- endif -%}

{%- endmacro %}

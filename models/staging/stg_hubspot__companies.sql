select
    company_id,
    name as company_name,
    kit_creator_id as creator_id
from {{ source('hubspot', 'companies') }}

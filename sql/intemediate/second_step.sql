/*
        transaction_type,
        transaction_id,
        transaction_date,
        transaction_amount,
*/

DROP SEQUENCE IF EXISTS joiner;
CREATE SEQUENCE joiner;
CREATE OR REPLACE TABLE inter.joiner_contributors_s2 AS
WITH mega_contributors AS (
    SELECT
        committee_identification,
        'individual contribution'::VARCHAR AS contribution_type,
        transaction_type,
        transaction_id,
        transaction_date,
        transaction_amount,
        amendment_indicator,
        report_type,
        primary_general_indicator,
        image_number,
        entity_type,
        contributor_lender_name,
        city,
        state,
        zip_code,
        employer,
        occupation,
        memo_code,
        memo_text,
        'NA' AS candidate_id,
        fec_record_number

    FROM
        inter.individual_contributions_s1
    UNION ALL
    SELECT
        committee_identification,
        'one committee to another'::VARCHAR AS contribution_type,
        transaction_type,
        transaction_id,
        transaction_date,
        transaction_amount,
        amendment_indicator,
        report_type,
        primary_general_indicator,
        image_number,
        entity_type,
        name AS contributor_lender_name,
        city,
        state,
        zip_code,
        employer,
        occupation,
        memo_cd AS memo_code,
        memo_text,
        'NA' AS candidate_id,
        fec_record_number
    FROM
        inter.one_commitee_to_another
    UNION ALL
    SELECT
        committee_identification,
        'commitee to candidate'::VARCHAR AS contribution_type,
        transaction_type,
        transaction_id,
        transaction_date,
        transaction_amount,
        amendment_indicator,
        report_type,
        primary_general_indicator,
        image_number,
        entity_type,
        name AS contributor_lender_name,
        city,
        state,
        zip_code,
        employer,
        occupation,
        memo_code,
        memo_text,
        candidate_id,
        fec_record_number
    FROM inter.commitees_to_canidates_s1
)

SELECT
    *,
    nextval('joiner')::BIGINT AS internal_id
FROM mega_contributors;
ALTER TABLE inter.joiner_contributors_s2
ADD PRIMARY KEY (internal_id);

---INSERT INTO inter.candidate_commitee_linkage
---    (
---        candidate_id,
---        candidate_election_year,
---        fec_election_year,
---        committee_id,
---        committee_type,
---        committee_design,
---        linkg_age
---    )
---
WITH trans AS (
    SELECT
        column0 AS candidate_id,
        column1::INT AS candidate_election_year,
        column2::INT AS fec_election_year,
        column3 AS committee_id,
        column4 AS committee_type,
        column5 AS committee_design,
        column6::INT AS linkg_age
    FROM
        stg.candidate_commitee_linkage
)

INSERT INTO inter.candidate_commitee_linkage BY NAME
SELECT *
FROM
    trans AS stglink
WHERE
    NOT EXISTS (
        SELECT 1
        FROM inter.candidate_commitee_linkage AS interlink
        WHERE
            interlink.candidate_id = stglink.candidate_id
            AND interlink.committee_id = stglink.committee_id
    )
QUALIFY row_number() OVER (
    PARTITION BY stglink.candidate_id, stglink.committee_id
    ORDER BY stglink.fec_election_year DESC
) = 1;

--------------------------------------------------------------------


WITH trans AS (
    SELECT
        column0 AS candidate_id,
        column1::INT AS candidate_election_year,
        column2::INT AS fec_election_year,
        column3 AS committee_id,
        column4 AS committee_type,
        column5 AS committee_design,
        column6::INT AS linkg_age
    FROM
        stg.candidate_commitee_linkage
)

INSERT INTO inter.candidate_commitee_linkage BY NAME
SELECT *
FROM
    trans AS stglink
WHERE
    NOT EXISTS (
        SELECT 1
        FROM inter.candidate_commitee_linkage AS interlink
        WHERE
            interlink.candidate_id = stglink.candidate_id
            AND interlink.committee_id = stglink.committee_id
    )
QUALIFY row_number() OVER (
    PARTITION BY stglink.candidate_id, stglink.committee_id
    ORDER BY stglink.fec_election_year DESC
) = 1;

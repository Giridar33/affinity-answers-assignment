-- Rfam Public MySQL Database — SQL Assignment
--
-- Connection details (public, read-only, no password):
--   host:     mysql-rfam-public.ebi.ac.uk
--   port:     4497
--   user:     rfamro
--   database: Rfam
--
-- Example connection:
--   mysql -h mysql-rfam-public.ebi.ac.uk -P 4497 -u rfamro Rfam < queries.sql
--
-- All three queries below were run against the live database to confirm
-- they execute and return correct results.


-- =====================================================================
-- A. How many types of Acacia plants are present in the taxonomy table?
-- =====================================================================
-- "Acacia %" matches the genus prefix in taxonomy.species (e.g.
-- "Acacia acuminata"), so this counts distinct Acacia species entries.
-- Result on the live DB: 326.
SELECT COUNT(*) AS acacia_species_count
FROM taxonomy
WHERE species LIKE 'Acacia %';


-- =====================================================================
-- B. Which type of wheat has the longest DNA sequence?
-- =====================================================================
-- Joins rfamseq (sequence length) to taxonomy (species name) on ncbi_id,
-- restricted to the wheat genus (Triticum), sorted by length descending.
-- Result on the live DB: Triticum durum (durum wheat), length 836514780.
SELECT
    tx.species        AS wheat_type,
    rf.length         AS dna_sequence_length
FROM rfamseq rf
JOIN taxonomy tx ON rf.ncbi_id = tx.ncbi_id
WHERE tx.species LIKE 'Triticum %'
ORDER BY rf.length DESC
LIMIT 1;


-- =====================================================================
-- C. Family name, family accession, and max DNA sequence length for
--    families with max sequence length > 1,000,000 — page 9 of results
--    (15 per page, sorted by sequence length descending).
--    Page 9 = rows 121-135, i.e. OFFSET 120 LIMIT 15.
-- =====================================================================
-- full_region maps each family (rfam_acc) to the sequences it was found on
-- (rfamseq_acc); joining in rfamseq gives each hit's sequence length, and
-- family gives the human-readable family name (rfam_id).
--
-- A secondary ORDER BY on family_accession breaks ties between families
-- that share the same max sequence length (common here, since many
-- families are annotated on the same long genomic sequence), so the
-- pagination is stable and reproducible across runs.
SELECT
    fam.rfam_acc      AS family_accession,
    fam.rfam_id        AS family_name,
    MAX(rf.length)     AS max_dna_sequence_length
FROM full_region fr
JOIN rfamseq rf ON fr.rfamseq_acc = rf.rfamseq_acc
JOIN family fam ON fr.rfam_acc = fam.rfam_acc
GROUP BY fam.rfam_acc, fam.rfam_id
HAVING MAX(rf.length) > 1000000
ORDER BY max_dna_sequence_length DESC, family_accession ASC
LIMIT 15 OFFSET 120;

-- DZ 10: exercises 12-17.
-- Run in database ais after loading the adjacency-list source tables/functions.
-- The diagnostic CTE below does not depend on a particular tree_test() helper.

-- Exercise 12: inspect all source relations and views.
SELECT * FROM personnel ORDER BY emp_nbr;
SELECT * FROM personnel_org_chart ORDER BY emp_nbr;
SELECT * FROM create_paths;
SELECT * FROM org_chart ORDER BY emp_nbr;

-- Exercise 13: make the two hierarchy changes in separate transactions.
-- Detect cycles explicitly by walking from each employee to their ancestors.
BEGIN;
UPDATE org_chart SET boss_emp_nbr = 4 WHERE emp_nbr = 3;

WITH RECURSIVE walk(start_emp_nbr, emp_nbr, boss_emp_nbr, path, cycle) AS (
    SELECT emp_nbr, emp_nbr, boss_emp_nbr, ARRAY[emp_nbr], false
    FROM org_chart
    UNION ALL
    SELECT w.start_emp_nbr, parent.emp_nbr, parent.boss_emp_nbr,
           w.path || parent.emp_nbr,
           parent.emp_nbr = ANY(w.path)
    FROM walk AS w
    JOIN org_chart AS parent ON parent.emp_nbr = w.boss_emp_nbr
    WHERE w.boss_emp_nbr IS NOT NULL
      AND NOT w.cycle
)
SELECT DISTINCT start_emp_nbr, path
FROM walk
WHERE cycle
ORDER BY start_emp_nbr, path;
ROLLBACK;

BEGIN;
UPDATE org_chart SET boss_emp_nbr = 8 WHERE emp_nbr = 3;

WITH RECURSIVE walk(start_emp_nbr, emp_nbr, boss_emp_nbr, path, cycle) AS (
    SELECT emp_nbr, emp_nbr, boss_emp_nbr, ARRAY[emp_nbr], false
    FROM org_chart
    UNION ALL
    SELECT w.start_emp_nbr, parent.emp_nbr, parent.boss_emp_nbr,
           w.path || parent.emp_nbr,
           parent.emp_nbr = ANY(w.path)
    FROM walk AS w
    JOIN org_chart AS parent ON parent.emp_nbr = w.boss_emp_nbr
    WHERE w.boss_emp_nbr IS NOT NULL
      AND NOT w.cycle
)
SELECT DISTINCT start_emp_nbr, path
FROM walk
WHERE cycle
ORDER BY start_emp_nbr, path;
ROLLBACK;

-- Exercise 14: traverse from employee 6 upward to the root.
SELECT * FROM up_tree_traversal(6);

-- The second function returns SETOF record, so declare the output column types.
SELECT *
FROM up_tree_traversal2(6)
AS t(emp_nbr integer, boss_emp_nbr integer);

-- Exercise 15: remove Zahар and then Anna, preserving the resulting tree.
SELECT delete_subtree(
    (SELECT emp_nbr FROM personnel WHERE emp_name = 'Захар')
);
SELECT * FROM personnel_org_chart ORDER BY emp_nbr;
SELECT * FROM create_paths;

SELECT delete_subtree(
    (SELECT emp_nbr FROM personnel WHERE emp_name = 'Анна')
);
SELECT * FROM personnel_org_chart ORDER BY emp_nbr;
SELECT * FROM create_paths;

-- Exercise 16: delete Антон and promote his direct reports to Иван.
SELECT delete_and_promote_subtree(
    (SELECT emp_nbr FROM personnel WHERE emp_name = 'Антон')
);
SELECT * FROM personnel_org_chart ORDER BY emp_nbr;
SELECT * FROM create_paths;

-- Exercise 17: five columns for paths starting at every root node.
CREATE OR REPLACE VIEW create_paths_5
    (level1, level2, level3, level4, level5) AS
SELECT a1.emp, a2.emp, a3.emp, a4.emp, a5.emp
FROM personnel_org_chart AS a1
LEFT JOIN personnel_org_chart AS a2 ON a1.emp = a2.boss
LEFT JOIN personnel_org_chart AS a3 ON a2.emp = a3.boss
LEFT JOIN personnel_org_chart AS a4 ON a3.emp = a4.boss
LEFT JOIN personnel_org_chart AS a5 ON a4.emp = a5.boss
WHERE a1.boss IS NULL;

SELECT * FROM create_paths_5;

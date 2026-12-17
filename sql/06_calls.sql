SET search_path TO eduplatform, public;

CALL check_enrollment(133, 1);
CALL check_enrollment(132, 3);
CALL check_enrollment(11, 3);
CALL check_enrollment(133, 7);
CALL check_enrollment(9999, 1);
CALL check_enrollment(133, 9999);

SELECT COUNT(*) AS certificates_before
FROM certificates;

CALL issue_certificates();

SELECT COUNT(*) AS certificates_after
FROM certificates;

CALL issue_certificates();

SELECT COUNT(*) AS certificates_after_second_call
FROM certificates;

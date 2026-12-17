CALL eduplatform.check_enrollment(133, 1);
CALL eduplatform.check_enrollment(132, 3);
CALL eduplatform.check_enrollment(11, 3);
CALL eduplatform.check_enrollment(133, 7);
CALL eduplatform.check_enrollment(9999, 1);
CALL eduplatform.check_enrollment(133, 9999);

SELECT COUNT(*) AS certificates_before
FROM eduplatform.certificates;

CALL eduplatform.issue_certificates();

SELECT COUNT(*) AS certificates_after
FROM eduplatform.certificates;

CALL eduplatform.issue_certificates();

SELECT COUNT(*) AS certificates_after_second_call
FROM eduplatform.certificates;
-- create profile and limit the access
CREATE PROFILE homeworkpf LIMIT
    PASSWORD_LIFE_TIME 30 -- Days
    FAILED_LOGIN_ATTEMPTS 3 --Time
    PASSWORD_LOCK_TIME 1 --Days
    IDLE_TIME 15 -- Minutes
    SESSIONS_PER_USER 2; --Sessions Number

-- Verify existing profile
SELECT RESOURCE_NAME, LIMIT
FROM DBA_PROFILES
WHERE PROFILE = 'HOMEWORKPF'
  AND RESOURCE_NAME IN (
                        'PASSWORD_LIFE_TIME',
                        'FAILED_LOGIN_ATTEMPTS',
                        'PASSWORD_LOCK_TIME',
                        'IDLE_TIME',
                        'SESSIONS_PER_USER'
    )
ORDER BY RESOURCE_NAME;


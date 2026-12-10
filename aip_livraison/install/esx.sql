-- EN: ESX only. Run once. Change 'courier' if you changed Config.Job.name.
-- FR : ESX seulement. À exécuter une fois. Changez 'courier' si vous avez changé Config.Job.name.

INSERT IGNORE INTO `jobs` (`name`, `label`) VALUES ('courier', 'Courier');

INSERT INTO `job_grades` (`job_name`, `grade`, `name`, `label`, `salary`, `skin_male`, `skin_female`) VALUES
    ('courier', 0, 'trainee', 'Trainee', 20, '{}', '{}'),
    ('courier', 1, 'courier', 'Courier', 30, '{}', '{}'),
    ('courier', 2, 'senior', 'Senior courier', 40, '{}', '{}'),
    ('courier', 3, 'boss', 'Manager', 60, '{}', '{}');

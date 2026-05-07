-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: May 06, 2026 at 07:43 PM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `opensis`
--

DELIMITER $$
--
-- Procedures
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `ATTENDANCE_CALC` (IN `cp_id` INT)   BEGIN
 DELETE FROM missing_attendance WHERE COURSE_PERIOD_ID=cp_id;
 INSERT INTO missing_attendance(SCHOOL_ID,SYEAR,SCHOOL_DATE,COURSE_PERIOD_ID,PERIOD_ID,TEACHER_ID,SECONDARY_TEACHER_ID) 
         SELECT s.ID AS SCHOOL_ID,acc.SYEAR,acc.SCHOOL_DATE,cp.COURSE_PERIOD_ID,cpv.PERIOD_ID, IF(tra.course_period_id=cp.course_period_id AND acc.school_date<tra.assign_date =true,tra.pre_teacher_id,cp.teacher_id) AS TEACHER_ID,
         cp.SECONDARY_TEACHER_ID FROM attendance_calendar acc INNER JOIN course_periods cp ON cp.CALENDAR_ID=acc.CALENDAR_ID INNER JOIN course_period_var cpv ON cp.COURSE_PERIOD_ID=cpv.COURSE_PERIOD_ID 
         AND (cpv.COURSE_PERIOD_DATE IS NULL AND position(substring('UMTWHFS' FROM DAYOFWEEK(acc.SCHOOL_DATE) FOR 1) IN cpv.DAYS)>0 OR cpv.COURSE_PERIOD_DATE IS NOT NULL AND cpv.COURSE_PERIOD_DATE=acc.SCHOOL_DATE) 
         INNER JOIN schools s ON s.ID=acc.SCHOOL_ID LEFT JOIN teacher_reassignment tra ON (cp.course_period_id=tra.course_period_id) INNER JOIN schedule sch ON sch.COURSE_PERIOD_ID=cp.COURSE_PERIOD_ID 
         AND sch.student_id IN(SELECT student_id FROM student_enrollment se WHERE sch.school_id=se.school_id AND sch.syear=se.syear AND start_date<=acc.school_date AND (end_date IS NULL OR end_date>=acc.school_date))
         AND (cp.MARKING_PERIOD_ID IS NOT NULL AND cp.MARKING_PERIOD_ID IN (SELECT MARKING_PERIOD_ID FROM school_years WHERE SCHOOL_ID=acc.SCHOOL_ID AND acc.SCHOOL_DATE BETWEEN START_DATE AND END_DATE UNION SELECT MARKING_PERIOD_ID FROM school_semesters WHERE SCHOOL_ID=acc.SCHOOL_ID AND acc.SCHOOL_DATE BETWEEN START_DATE AND END_DATE UNION SELECT MARKING_PERIOD_ID FROM school_quarters WHERE SCHOOL_ID=acc.SCHOOL_ID AND acc.SCHOOL_DATE BETWEEN START_DATE AND END_DATE) OR (cp.MARKING_PERIOD_ID IS NULL AND acc.school_date BETWEEN cp.begin_date AND cp.end_date))
         AND sch.START_DATE<=acc.SCHOOL_DATE AND (sch.END_DATE IS NULL OR sch.END_DATE>=acc.SCHOOL_DATE ) AND cpv.DOES_ATTENDANCE='Y' AND acc.SCHOOL_DATE<CURDATE() AND cp.course_period_id=cp_id 
         AND NOT EXISTS (SELECT '' FROM  attendance_completed ac WHERE ac.SCHOOL_DATE=acc.SCHOOL_DATE AND ac.COURSE_PERIOD_ID=cp.COURSE_PERIOD_ID AND ac.PERIOD_ID=cpv.PERIOD_ID 
         AND IF(tra.course_period_id=cp.course_period_id AND acc.school_date<=tra.assign_date =true,ac.staff_id=tra.pre_teacher_id,ac.staff_id=cp.teacher_id))  AND isDateInMarkingPeriodWorkingDates(cp.marking_period_id, acc.SCHOOL_DATE) 
         GROUP BY acc.SCHOOL_DATE,cp.COURSE_PERIOD_ID,cp.TEACHER_ID,cpv.PERIOD_ID;
 END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `ATTENDANCE_CALC_BY_DATE` (IN `sch_dt` DATE, IN `year` INT, IN `school` INT)   BEGIN
  DELETE FROM missing_attendance WHERE SCHOOL_DATE=sch_dt AND SYEAR=year AND SCHOOL_ID=school;
  INSERT INTO missing_attendance(SCHOOL_ID,SYEAR,SCHOOL_DATE,COURSE_PERIOD_ID,PERIOD_ID,TEACHER_ID,SECONDARY_TEACHER_ID) SELECT s.ID AS SCHOOL_ID,acc.SYEAR,acc.SCHOOL_DATE,cp.COURSE_PERIOD_ID,cpv.PERIOD_ID, IF(tra.course_period_id=cp.course_period_id AND acc.school_date<tra.assign_date =true,tra.pre_teacher_id,cp.teacher_id) AS TEACHER_ID,cp.SECONDARY_TEACHER_ID FROM attendance_calendar acc INNER JOIN marking_periods mp ON mp.SYEAR=acc.SYEAR AND mp.SCHOOL_ID=acc.SCHOOL_ID AND acc.SCHOOL_DATE BETWEEN mp.START_DATE AND mp.END_DATE INNER JOIN course_periods cp ON cp.MARKING_PERIOD_ID=mp.MARKING_PERIOD_ID  AND cp.CALENDAR_ID=acc.CALENDAR_ID INNER JOIN course_period_var cpv ON cp.COURSE_PERIOD_ID=cpv.COURSE_PERIOD_ID AND cpv.DOES_ATTENDANCE='Y' LEFT JOIN teacher_reassignment tra ON (cp.course_period_id=tra.course_period_id) INNER JOIN school_periods sp ON sp.SYEAR=acc.SYEAR AND sp.SCHOOL_ID=acc.SCHOOL_ID AND sp.PERIOD_ID=cpv.PERIOD_ID AND (sp.BLOCK IS NULL AND position(substring('UMTWHFS' FROM DAYOFWEEK(acc.SCHOOL_DATE) FOR 1) IN cpv.DAYS)>0 OR sp.BLOCK IS NOT NULL AND acc.BLOCK IS NOT NULL AND sp.BLOCK=acc.BLOCK) INNER JOIN schools s ON s.ID=acc.SCHOOL_ID INNER JOIN schedule sch ON sch.COURSE_PERIOD_ID=cp.COURSE_PERIOD_ID AND sch.START_DATE<=acc.SCHOOL_DATE AND (sch.END_DATE IS NULL OR sch.END_DATE>=acc.SCHOOL_DATE )  LEFT JOIN attendance_completed ac ON ac.SCHOOL_DATE=acc.SCHOOL_DATE AND IF(tra.course_period_id=cp.course_period_id AND acc.school_date<tra.assign_date =true,ac.staff_id=tra.pre_teacher_id,ac.staff_id=cp.teacher_id) AND ac.PERIOD_ID=sp.PERIOD_ID WHERE acc.SYEAR=year AND acc.SCHOOL_ID=school AND (acc.MINUTES IS NOT NULL AND acc.MINUTES>0) AND acc.SCHOOL_DATE=sch_dt AND ac.STAFF_ID IS NULL AND isDateInMarkingPeriodWorkingDates(cp.marking_period_id, acc.SCHOOL_DATE)  GROUP BY s.TITLE,acc.SCHOOL_DATE,cp.TITLE,cp.COURSE_PERIOD_ID,cp.TEACHER_ID;
 END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `CALC_MISSING_ATTENDANCE` ()   BEGIN
 
 DECLARE schedule_exit INT;
 DECLARE ini_last_update INT;
 DECLARE count_schools INT DEFAULT 0;
 DECLARE inc INT DEFAULT 0;
 DECLARE userschool INT;
 DECLARE schoolyear INT;
 DECLARE last_update DATE;
 
 DECLARE count_missing_attendance INT DEFAULT 0;
 DECLARE inc_miss_att INT DEFAULT 0;
 DECLARE pr_id INT;
 DECLARE sch_date DATE;
 DECLARE staff_id INT;
 DECLARE c_id INT;
 DECLARE sch_qr INT;
 DECLARE att_qr INT;
 
 SELECT COUNT(*) INTO count_schools FROM `schools`;
 
 SET inc = 0;
 
 WHILE inc < count_schools DO 
 
     SELECT id INTO userschool FROM `schools` LIMIT inc,1;
 
     SELECT syear INTO schoolyear FROM `school_years` WHERE school_id = userschool AND CURDATE() BETWEEN START_DATE AND END_DATE;
 
 
     SELECT COUNT(*) INTO count_missing_attendance FROM missing_attendance WHERE syear = schoolyear;
 
     SET inc_miss_att = 0;
 
     CREATE TABLE IF NOT EXISTS `temp_missing_attendance_delete`(`del_ma_staff_id` INT(11), `del_ma_school_date` DATE, `del_ma_period_id` INT(11));
 
     WHILE inc_miss_att < count_missing_attendance DO 
 
         SELECT PERIOD_ID, SCHOOL_DATE, TEACHER_ID, COURSE_PERIOD_ID INTO pr_id, sch_date, staff_id, c_id FROM missing_attendance WHERE syear = schoolyear LIMIT inc_miss_att,1;
 
         SELECT COUNT(DISTINCT(student_id)) INTO sch_qr FROM schedule WHERE (END_DATE IS NULL OR END_DATE >= sch_date) AND START_DATE <= sch_date AND course_period_id = c_id;
 
         SELECT COUNT(DISTINCT(student_id)) INTO att_qr FROM attendance_period WHERE SCHOOL_DATE = sch_date AND PERIOD_ID = pr_id AND course_period_id = c_id;
 
         IF sch_qr = att_qr THEN 
             INSERT INTO `temp_missing_attendance_delete` (`del_ma_staff_id`, `del_ma_school_date`, `del_ma_period_id`) VALUES (staff_id, sch_date, pr_id);
         END IF;
 
         SET inc_miss_att = inc_miss_att + 1;
 
     END WHILE;
 
     DELETE FROM missing_attendance WHERE (TEACHER_ID, SCHOOL_DATE, PERIOD_ID) IN (SELECT `del_ma_staff_id` AS TEACHER_ID, `del_ma_school_date` AS SCHOOL_DATE, `del_ma_period_id` AS PERIOD_ID FROM `temp_missing_attendance_delete`);
 
     DROP TABLE IF EXISTS `temp_missing_attendance_delete`;
 
 
 
     SELECT ID INTO schedule_exit FROM schedule WHERE syear = schoolyear AND school_id = userschool LIMIT 0,1;
     
     IF schedule_exit != '' THEN 
 
         SELECT MAX(VALUE) INTO ini_last_update FROM program_config WHERE PROGRAM = 'MissingAttendance' AND TITLE = 'LAST_UPDATE' AND SYEAR = schoolyear AND SCHOOL_ID = userschool;
 
         IF ini_last_update != '' THEN 
 
             IF ini_last_update < CURDATE() THEN 
 
                 SELECT MAX(VALUE) AS VALUE INTO last_update FROM `program_config` WHERE PROGRAM = 'MissingAttendance' AND TITLE = 'LAST_UPDATE' AND SYEAR = schoolyear AND SCHOOL_ID = userschool;
               
                 INSERT INTO `missing_attendance`(SCHOOL_ID,SYEAR,SCHOOL_DATE,COURSE_PERIOD_ID,PERIOD_ID,TEACHER_ID,SECONDARY_TEACHER_ID) 
                     SELECT s.ID AS SCHOOL_ID,acc.SYEAR,acc.SCHOOL_DATE,cp.COURSE_PERIOD_ID,cpv.PERIOD_ID, IF(tra.course_period_id=cp.course_period_id AND acc.school_date<tra.assign_date =true,tra.pre_teacher_id,cp.teacher_id) AS TEACHER_ID,
                     cp.SECONDARY_TEACHER_ID FROM attendance_calendar acc INNER JOIN course_periods cp ON cp.CALENDAR_ID=acc.CALENDAR_ID INNER JOIN course_period_var cpv ON cp.COURSE_PERIOD_ID=cpv.COURSE_PERIOD_ID 
                     AND (cpv.COURSE_PERIOD_DATE IS NULL AND position(substring('UMTWHFS' FROM DAYOFWEEK(acc.SCHOOL_DATE) FOR 1) IN cpv.DAYS)>0 OR cpv.COURSE_PERIOD_DATE IS NOT NULL AND cpv.COURSE_PERIOD_DATE=acc.SCHOOL_DATE)
                     INNER JOIN schools s ON s.ID=acc.SCHOOL_ID LEFT JOIN teacher_reassignment tra ON (cp.course_period_id=tra.course_period_id) INNER JOIN schedule sch ON sch.COURSE_PERIOD_ID=cp.COURSE_PERIOD_ID 
                     AND sch.student_id IN(SELECT student_id FROM student_enrollment se WHERE sch.school_id=se.school_id AND sch.syear=se.syear AND start_date<=acc.school_date AND (end_date IS NULL OR end_date>=acc.school_date))
                     AND (cp.MARKING_PERIOD_ID IN (SELECT MARKING_PERIOD_ID FROM school_years WHERE SCHOOL_ID=acc.SCHOOL_ID AND acc.SCHOOL_DATE BETWEEN START_DATE AND END_DATE UNION SELECT MARKING_PERIOD_ID FROM school_semesters WHERE SCHOOL_ID=acc.SCHOOL_ID AND acc.SCHOOL_DATE BETWEEN START_DATE AND END_DATE UNION SELECT MARKING_PERIOD_ID FROM school_quarters WHERE SCHOOL_ID=acc.SCHOOL_ID AND acc.SCHOOL_DATE BETWEEN START_DATE AND END_DATE) or cp.MARKING_PERIOD_ID is NULL OR acc.school_date BETWEEN cp.begin_date AND cp.end_date)
                     AND sch.START_DATE<=acc.SCHOOL_DATE AND (sch.END_DATE IS NULL OR sch.END_DATE>=acc.SCHOOL_DATE ) AND cpv.DOES_ATTENDANCE='Y' AND acc.SCHOOL_DATE<=CURDATE() AND acc.SCHOOL_DATE > last_update AND acc.syear = schoolyear AND acc.SCHOOL_ID = userschool 
                     AND NOT EXISTS (SELECT '' FROM  attendance_completed ac WHERE ac.SCHOOL_DATE=acc.SCHOOL_DATE AND ac.COURSE_PERIOD_ID=cp.COURSE_PERIOD_ID AND ac.PERIOD_ID=cpv.PERIOD_ID) AND isDateInMarkingPeriodWorkingDates(cp.MARKING_PERIOD_ID, acc.SCHOOL_DATE) 
                     GROUP BY acc.SCHOOL_DATE,cp.COURSE_PERIOD_ID,cpv.PERIOD_ID;
 
                 UPDATE `program_config` SET VALUE=CURDATE() WHERE PROGRAM='MissingAttendance' AND SCHOOL_ID = userschool AND TITLE='LAST_UPDATE';
 
             END IF;
 
         END IF;
 
     END IF;
 
   
     SET inc = inc + 1;
 
 END WHILE;
 
 END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `EXEC_TEACHER_REASSIGNMENT` ()   BEGIN
 
 DECLARE count_teacher_reassignment INT DEFAULT 0;
 DECLARE inc_tech_reassn INT DEFAULT 0;
 DECLARE reassign_cp_value_assign_date DATE;
 DECLARE reassign_cp_value_teacher_id INT;
 DECLARE reassign_cp_value_pre_teacher_id INT;
 DECLARE reassign_cp_value_course_period_id INT;
 DECLARE get_pname_cp_name VARCHAR(100);
 
 
 SELECT COUNT(*) INTO count_teacher_reassignment FROM teacher_reassignment WHERE ASSIGN_DATE <= CURDATE() AND UPDATED = 'N';
 
 SET inc_tech_reassn = 0;
 
 CREATE TABLE IF NOT EXISTS `temp_teacher_reassignment`(`ra_cp_id` INT(11));
 
 WHILE inc_tech_reassn < count_teacher_reassignment DO 
 
     SELECT COURSE_PERIOD_ID, TEACHER_ID, PRE_TEACHER_ID, ASSIGN_DATE INTO reassign_cp_value_course_period_id, reassign_cp_value_teacher_id, reassign_cp_value_pre_teacher_id, reassign_cp_value_assign_date FROM teacher_reassignment WHERE ASSIGN_DATE <= CURDATE() AND UPDATED = 'N' LIMIT inc_tech_reassn,1;
 
     IF reassign_cp_value_assign_date <= CURDATE() THEN 
         SELECT CONCAT(IF(cp.marking_period_id!='',IF(cp.mp!='FY',CONCAT(mp.short_name),''),'Custom - '),cp.short_name,' - ',CONCAT_WS(' ',st.first_name,st.middle_name,st.last_name)) AS CP_NAME INTO get_pname_cp_name FROM course_periods cp,course_period_var cpv,school_periods sp,marking_periods mp,staff st WHERE cpv.period_id=sp.period_id and (cp.marking_period_id=mp.marking_period_id or cp.marking_period_id is NULL) and st.staff_id = reassign_cp_value_teacher_id  AND cp.COURSE_PERIOD_ID=cpv.COURSE_PERIOD_ID AND cp.COURSE_PERIOD_ID = reassign_cp_value_course_period_id LIMIT 1;
 
         UPDATE course_periods SET TITLE = get_pname_cp_name, teacher_id = reassign_cp_value_teacher_id WHERE COURSE_PERIOD_ID = reassign_cp_value_course_period_id;
 
         INSERT INTO `temp_teacher_reassignment` (`ra_cp_id`) VALUES (reassign_cp_value_course_period_id);
 
         UPDATE missing_attendance SET TEACHER_ID = reassign_cp_value_teacher_id WHERE TEACHER_ID = reassign_cp_value_pre_teacher_id AND COURSE_PERIOD_ID = reassign_cp_value_course_period_id;
     END IF;
 
     SET inc_tech_reassn = inc_tech_reassn + 1;
 
 END WHILE;
 
 UPDATE teacher_reassignment SET UPDATED = 'Y', LAST_UPDATED = CURRENT_TIMESTAMP WHERE assign_date <= CURDATE() AND UPDATED = 'N' AND COURSE_PERIOD_ID IN(SELECT `ra_cp_id` AS COURSE_PERIOD_ID FROM `temp_teacher_reassignment`);
 
 DROP TABLE IF EXISTS `temp_teacher_reassignment`;
 
 
 END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `SEAT_COUNT` ()   BEGIN
 UPDATE course_periods SET filled_seats=filled_seats-1 WHERE COURSE_PERIOD_ID IN (SELECT COURSE_PERIOD_ID FROM schedule WHERE end_date IS NOT NULL AND end_date < CURDATE() AND dropped='N');
 UPDATE schedule SET dropped='Y' WHERE end_date IS NOT NULL AND end_date < CURDATE() AND dropped='N';
 END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `SEAT_FILL` ()   BEGIN
 UPDATE course_periods SET filled_seats=filled_seats+1 WHERE COURSE_PERIOD_ID IN (SELECT COURSE_PERIOD_ID FROM schedule WHERE dropped='Y' AND ( end_date IS NULL OR end_date >= CURDATE()));
 UPDATE schedule SET dropped='N' WHERE dropped='Y' AND ( end_date IS NULL OR end_date >= CURDATE()) ;
 END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `TEACHER_REASSIGNMENT` ()   BEGIN
 UPDATE course_periods cp,course_period_var cpv,teacher_reassignment tr,school_periods sp,marking_periods mp,staff st SET cp.title=CONCAT(sp.title,IF(cp.mp<>'FY',CONCAT(' - ',mp.short_name),''),IF(CHAR_LENGTH(cpv.days)<5,CONCAT(' - ',cpv.days),''),' - ',cp.short_name,' - ',CONCAT_WS(' ',st.first_name,st.middle_name,st.last_name)), cp.teacher_id=tr.teacher_id WHERE cpv.period_id=sp.period_id and cp.marking_period_id=mp.marking_period_id and st.staff_id=tr.teacher_id and cp.course_period_id=tr.course_period_id AND assign_date <= CURDATE() AND updated='N' AND cp.COURSE_PERIOD_ID=cpv.COURSE_PERIOD_ID; 
  UPDATE teacher_reassignment SET updated='Y' WHERE assign_date <=CURDATE() AND updated='N';
 END$$

--
-- Functions
--
CREATE DEFINER=`root`@`localhost` FUNCTION `CALC_CUM_GPA_MP` (`mp_id` INT) RETURNS INT(11)  BEGIN
 
 DECLARE req_mp INT DEFAULT 0;
 DECLARE done INT DEFAULT 0;
 DECLARE gp_points DECIMAL(10,2);
 DECLARE student_id INT;
 DECLARE gp_points_weighted DECIMAL(10,2);
 DECLARE divisor DECIMAL(10,2);
 DECLARE credit_earned DECIMAL(10,2);
 DECLARE cgpa DECIMAL(10,2);
 
 DECLARE cur1 CURSOR FOR
    SELECT srcg.student_id,
                   IF(ISNULL(sum(srcg.unweighted_gp)),  (SUM(srcg.weighted_gp*srcg.credit_earned)),
                       IF(ISNULL(sum(srcg.weighted_gp)), SUM(srcg.unweighted_gp*srcg.credit_earned),
                          ( SUM(srcg.unweighted_gp*srcg.credit_attempted)+ SUM(srcg.weighted_gp*srcg.credit_earned))
                         ))as gp_points,
 
                       SUM(srcg.weighted_gp*srcg.credit_earned) as gp_points_weighted,
                       SUM(srcg.credit_attempted) as divisor,
                       SUM(srcg.credit_earned) as credit_earned,
    		      IF(ISNULL(sum(srcg.unweighted_gp)),  (SUM(srcg.weighted_gp*srcg.credit_earned))/ sum(srcg.credit_attempted),
                           IF(ISNULL(sum(srcg.weighted_gp)), SUM(srcg.unweighted_gp*srcg.credit_earned)/sum(srcg.credit_attempted),
                              ( SUM(srcg.unweighted_gp*srcg.credit_attempted)+ SUM(srcg.weighted_gp*srcg.credit_earned))/sum(srcg.credit_attempted)
                             )
                          ) as cgpa
 
             FROM marking_periods mp,temp_cum_gpa srcg
             INNER JOIN schools sc ON sc.id=srcg.school_id
             WHERE srcg.marking_period_id= mp.marking_period_id AND srcg.gp_scale<>0 AND srcg.marking_period_id NOT LIKE 'E%'
             AND mp.marking_period_id IN (SELECT marking_period_id  FROM marking_periods WHERE mp_type=req_mp )
             GROUP BY srcg.student_id;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;
 
 
   CREATE TEMPORARY TABLE tmp(
     student_id int,
     sum_weighted_factors decimal(10,6),
     count_weighted_factors int,
     sum_unweighted_factors decimal(10,6),
     count_unweighted_factors int,
     grade_level_short varchar(10)
   );
 
   INSERT INTO tmp(student_id,sum_weighted_factors,count_weighted_factors,
     sum_unweighted_factors, count_unweighted_factors,grade_level_short)
   SELECT
     srcg.student_id,
     SUM(srcg.weighted_gp/s.reporting_gp_scale) AS sum_weighted_factors,
     COUNT(*) AS count_weighted_factors,
     SUM(srcg.unweighted_gp/srcg.gp_scale) AS sum_unweighted_factors,
     COUNT(*) AS count_unweighted_factors,
     eg.short_name
   FROM student_report_card_grades srcg
   INNER JOIN schools s ON s.id=srcg.school_id
   LEFT JOIN enroll_grade eg on eg.student_id=srcg.student_id AND eg.syear=srcg.syear AND eg.school_id=srcg.school_id
   WHERE srcg.marking_period_id=mp_id AND srcg.gp_scale<>0 AND srcg.marking_period_id NOT LIKE 'E%'
   GROUP BY srcg.student_id,eg.short_name;
 
  /* UPDATE student_mp_stats sms
     INNER JOIN tmp t on t.student_id=sms.student_id
   SET
     sms.sum_weighted_factors=t.sum_weighted_factors,
     sms.count_weighted_factors=t.count_weighted_factors,
     sms.sum_unweighted_factors=t.sum_unweighted_factors,
     sms.count_unweighted_factors=t.count_unweighted_factors
   WHERE sms.marking_period_id=mp_id;*/
 
   /*INSERT INTO student_mp_stats(student_id,marking_period_id,sum_weighted_factors,count_weighted_factors,
     sum_unweighted_factors,count_unweighted_factors,grade_level_short)
   SELECT
       t.student_id,
       mp_id,
       t.sum_weighted_factors,
       t.count_weighted_factors,
       t.sum_unweighted_factors,
       t.count_unweighted_factors,
       t.grade_level_short
     FROM tmp t
     LEFT JOIN student_mp_stats sms ON sms.student_id=t.student_id AND sms.marking_period_id=mp_id
     WHERE sms.student_id IS NULL;*/
 
   INSERT INTO student_gpa_calculated (student_id,marking_period_id)
   SELECT
       t.student_id,
       mp_id
     FROM tmp t
     LEFT JOIN student_gpa_calculated sms ON sms.student_id=t.student_id AND sms.marking_period_id=mp_id
     WHERE sms.student_id IS NULL;
 
 /*  UPDATE student_mp_stats g
     INNER JOIN (
 	SELECT s.student_id,
 		SUM(s.weighted_gp/sc.reporting_gp_scale)/COUNT(*) AS cum_weighted_factor,
 		SUM(s.unweighted_gp/s.gp_scale)/COUNT(*) AS cum_unweighted_factor
 	FROM student_report_card_grades s
 	INNER JOIN schools sc ON sc.id=s.school_id
 	LEFT JOIN course_periods p ON p.course_period_id=s.course_period_id
 	WHERE p.marking_period_id IS NULL OR p.marking_period_id=s.marking_period_id
 	GROUP BY student_id) gg ON gg.student_id=g.student_id
     SET g.cum_unweighted_factor=gg.cum_unweighted_factor, g.cum_weighted_factor=gg.cum_weighted_factor;*/
 
   UPDATE student_gpa_calculated g
     INNER JOIN (
 	SELECT s.student_id,
 		SUM(s.weighted_gp/sc.reporting_gp_scale)/COUNT(*) AS cum_weighted_factor,
 		SUM(s.unweighted_gp/s.gp_scale)/COUNT(*) AS cum_unweighted_factor
 	FROM student_report_card_grades s
 	INNER JOIN schools sc ON sc.id=s.school_id
 	LEFT JOIN course_periods p ON p.course_period_id=s.course_period_id
 	WHERE p.marking_period_id IS NULL OR p.marking_period_id=s.marking_period_id
 	GROUP BY student_id) gg ON gg.student_id=g.student_id
     SET g.cum_unweighted_factor=gg.cum_unweighted_factor;
 
 
     SELECT mp_type INTO @mp_type FROM marking_periods WHERE marking_period_id=mp_id;
 
  
     IF @mp_type = 'quarter'  THEN
            set req_mp = 'quarter';
     ELSEIF @mp_type = 'semester'  THEN
         IF EXISTS(SELECT student_id FROM student_report_card_grades srcg WHERE srcg.marking_period_id IN (SELECT marking_period_id  FROM marking_periods WHERE mp_type=@mp_type)) THEN
            set req_mp  = 'semester';
        ELSE
            set req_mp  = 'quarter';
         END IF;
    ELSEIF @mp_type = 'year'  THEN
            IF EXISTS(SELECT student_id FROM student_report_card_grades srcg WHERE srcg.MARKING_PERIOD_ID IN (SELECT marking_period_id  FROM marking_periods WHERE mp_type='semester')
                      UNION  SELECT student_id FROM student_report_card_grades srcg WHERE srcg.MARKING_PERIOD_ID IN (SELECT marking_period_id  FROM history_marking_periods WHERE mp_type='semester')
                      ) THEN
                  set req_mp  = 'semester';
          
           ELSE
                   set req_mp  = 'quarter ';
             END IF;
    END IF;
 
 
 
 open cur1;
 fetch cur1 into student_id, gp_points,gp_points_weighted,divisor,credit_earned,cgpa;
 
 while not done DO
     IF EXISTS(SELECT student_id FROM student_gpa_calculated WHERE  student_gpa_calculated.student_id=student_id) THEN
     UPDATE student_gpa_calculated gc
                SET gc.cgpa=cgpa where gc.student_id=student_id and gc.marking_period_id=mp_id;
     ELSE
         INSERT INTO student_gpa_running(student_id,marking_period_id,mp,cgpa)
           VALUES(student_id,mp_id,mp_id,cgpa);
     END IF;
 fetch cur1 into student_id, gp_points,gp_points_weighted,divisor,credit_earned,cgpa;
 END WHILE;
 /*while not done DO
     IF EXISTS(SELECT student_id FROM student_gpa_running WHERE  student_gpa_running.student_id=student_id) THEN
     UPDATE student_gpa_running gc
                SET gpa_points=gp_points,gpa_points_weighted=gp_points_weighted,gc.divisor=divisor,credit_earned=credit_earned,gc.cgpa=cgpa where gc.student_id=student_id;
     ELSE
         INSERT INTO student_gpa_running(student_id,marking_period_id,gpa_points,gpa_points_weighted, divisor,credit_earned,cgpa)
           VALUES(student_id,mp_id,gp_points,gp_points_weighted,divisor,credit_earned,cgpa);
     END IF;
 fetch cur1 into student_id, gp_points,gp_points_weighted,divisor,credit_earned,cgpa;
 END WHILE;*/
 CLOSE cur1;
 
 
 RETURN 1;
 
 END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `CALC_GPA_MP` (`s_id` INT, `mp_id` INT) RETURNS INT(11)  BEGIN
   SELECT
     SUM(srcg.weighted_gp/s.reporting_gp_scale) AS sum_weighted_factors, 
     COUNT(*) AS count_weighted_factors,                        
     SUM(srcg.unweighted_gp/srcg.gp_scale) AS sum_unweighted_factors, 
     COUNT(*) AS count_unweighted_factors,
    IF(ISNULL(sum(srcg.unweighted_gp)),  (SUM(srcg.weighted_gp*srcg.credit_earned))/ sum(srcg.credit_attempted),
                       IF(ISNULL(sum(srcg.weighted_gp)), SUM(srcg.unweighted_gp*srcg.credit_earned)/sum(srcg.credit_attempted),
                          ( SUM(srcg.unweighted_gp*srcg.credit_attempted)+ SUM(srcg.weighted_gp*srcg.credit_earned))/sum(srcg.credit_attempted)
                         )
       ),
     
     SUM(srcg.weighted_gp*srcg.credit_earned)/(select sum(sg.credit_attempted) from student_report_card_grades sg where sg.marking_period_id=mp_id AND sg.student_id=s_id
                                                   AND sg.weighted_gp  IS NOT NULL  AND sg.unweighted_gp IS NULL AND sg.course_period_id IS NOT NULL GROUP BY sg.student_id, sg.marking_period_id) ,
     SUM(srcg.unweighted_gp*srcg.credit_earned)/ (select sum(sg.credit_attempted) from student_report_card_grades sg where sg.marking_period_id=mp_id AND sg.student_id=s_id
                                                      AND sg.unweighted_gp  IS NOT NULL  AND sg.weighted_gp IS NULL AND sg.course_period_id IS NOT NULL GROUP BY sg.student_id, sg.marking_period_id) ,
     eg.short_name
   INTO
     @sum_weighted_factors,
     @count_weighted_factors,
     @sum_unweighted_factors,
     @count_unweighted_factors,
     @gpa,
     @weighted_gpa,
     @unweighted_gpa,
     @grade_level_short
   FROM student_report_card_grades srcg
   INNER JOIN schools s ON s.id=srcg.school_id
 INNER JOIN course_periods cp ON cp.course_period_id=srcg.course_period_id
 INNER JOIN report_card_grade_scales rcgs ON rcgs.id=cp.grade_scale_id
   LEFT JOIN enroll_grade eg on eg.student_id=srcg.student_id AND eg.syear=srcg.syear AND eg.school_id=srcg.school_id
   WHERE srcg.marking_period_id=mp_id AND srcg.student_id=s_id AND srcg.gp_scale<>0 AND srcg.course_period_id IS NOT NULL AND (rcgs.gpa_cal='Y' OR cp.grade_scale_id IS NULL) AND srcg.marking_period_id NOT LIKE 'E%'
   AND (eg.START_DATE IS NULL OR eg.START_DATE='0000-00-00'  OR eg.START_DATE<=CURDATE()) AND (eg.END_DATE IS NULL OR eg.END_DATE='0000-00-00'  OR eg.END_DATE>=CURDATE())  
   GROUP BY srcg.student_id,eg.short_name;
 
   /*IF EXISTS(SELECT NULL FROM student_mp_stats WHERE marking_period_id=mp_id AND student_id=s_id) THEN
     UPDATE student_mp_stats
     SET
       sum_weighted_factors=@sum_weighted_factors,
       count_weighted_factors=@count_weighted_factors,
       sum_unweighted_factors=@sum_unweighted_factors,
       count_unweighted_factors=@count_unweighted_factors
     WHERE marking_period_id=mp_id AND student_id=s_id;
   ELSE
     INSERT INTO student_mp_stats(student_id,marking_period_id,sum_weighted_factors,count_weighted_factors,
         sum_unweighted_factors,count_unweighted_factors,grade_level_short)
       VALUES(s_id,mp_id,@sum_weighted_factors,@count_weighted_factors,@sum_unweighted_factors,
         @count_unweighted_factors,@grade_level_short);
   END IF;
 
   UPDATE student_mp_stats g
     INNER JOIN (
 	SELECT s.student_id,
 		SUM(s.weighted_gp/sc.reporting_gp_scale)/COUNT(*) AS cum_weighted_factor,
 		SUM(s.unweighted_gp/s.gp_scale)/COUNT(*) AS cum_unweighted_factor
 	FROM student_report_card_grades s
 	INNER JOIN schools sc ON sc.id=s.school_id
 	LEFT JOIN course_periods p ON p.course_period_id=s.course_period_id
 	WHERE s.course_period_id IS NOT NULL AND p.marking_period_id IS NULL OR p.marking_period_id=s.marking_period_id
 	GROUP BY student_id) gg ON gg.student_id=g.student_id
     SET g.cum_unweighted_factor=gg.cum_unweighted_factor, g.cum_weighted_factor=gg.cum_weighted_factor
     WHERE g.student_id=s_id;*/
 
   IF NOT EXISTS(SELECT NULL FROM student_gpa_calculated WHERE marking_period_id=mp_id AND student_id=s_id) THEN
     INSERT INTO student_gpa_calculated (student_id,marking_period_id)
       VALUES(s_id,mp_id);
   END IF;
 
   UPDATE student_gpa_calculated g
     INNER JOIN (
 	SELECT s.student_id,
 		SUM(s.unweighted_gp/s.gp_scale)/COUNT(*) AS cum_unweighted_factor
 	FROM student_report_card_grades s
 	INNER JOIN schools sc ON sc.id=s.school_id
 	LEFT JOIN course_periods p ON p.course_period_id=s.course_period_id
 	WHERE s.course_period_id IS NOT NULL AND p.marking_period_id IS NULL OR p.marking_period_id=s.marking_period_id
 	GROUP BY student_id) gg ON gg.student_id=g.student_id
     SET g.cum_unweighted_factor=gg.cum_unweighted_factor
     WHERE g.student_id=s_id;
 
 IF EXISTS(SELECT student_id FROM student_gpa_calculated WHERE marking_period_id=mp_id AND student_id=s_id) THEN
     UPDATE student_gpa_calculated
     SET
       gpa            = @gpa,
       weighted_gpa   =@weighted_gpa,
       unweighted_gpa =@unweighted_gpa,
  	   grade_level_short =@grade_level_short
 
     WHERE marking_period_id=mp_id AND student_id=s_id;
   ELSE
         INSERT INTO student_gpa_calculated(student_id,marking_period_id,mp,gpa,weighted_gpa,unweighted_gpa,grade_level_short)
             VALUES(s_id,mp_id,mp_id,@gpa,@weighted_gpa,@unweighted_gpa,@grade_level_short  );
                    
 
    END IF;
 
   RETURN 0;
 END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `CREDIT` (`cp_id` INT, `mp_id` INT) RETURNS DECIMAL(10,3)  BEGIN
   SELECT credits,IF(ISNULL(marking_period_id),'Y',marking_period_id),mp INTO @credits,@marking_period_id,@mp FROM course_periods WHERE course_period_id=cp_id;
    SELECT mp_type INTO @mp_type FROM marking_periods WHERE marking_period_id=mp_id;
   
 IF @marking_period_id='Y' THEN 
 RETURN @credits;
    ELSEIF   @marking_period_id=mp_id THEN
     RETURN @credits;
 ELSEIF @mp = 'QTR' AND @mp_type = 'semester' THEN
      RETURN @credits;
    ELSEIF @mp='FY' AND @mp_type='semester' THEN
      SELECT COUNT(*) INTO @val FROM marking_periods WHERE parent_id=@marking_period_id GROUP BY parent_id;
    ELSEIF @mp = 'FY' AND @mp_type = 'quarter' THEN
      SELECT count(*) into @val FROM marking_periods WHERE grandparent_id=@marking_period_id GROUP BY grandparent_id;
    ELSEIF @mp = 'SEM' AND @mp_type = 'quarter' THEN
      SELECT count(*) into @val FROM marking_periods WHERE parent_id=@marking_period_id GROUP BY parent_id;
    ELSE
      RETURN 0;
    END IF;
    IF @val > 0 THEN
      RETURN @credits/@val;
    END IF;
    RETURN 0;
 END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `fn_marking_period_seq` () RETURNS INT(11)  BEGIN
   INSERT INTO marking_period_id_generator VALUES(NULL);
 RETURN LAST_INSERT_ID();
 END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `isDateInMarkingPeriodWorkingDates` (`marking_period` INT(10), `date` DATE) RETURNS TINYINT(1)  BEGIN
     IF marking_period IS NULL THEN
             RETURN TRUE;
         END IF;
 
     IF NOT EXISTS(
         SELECT *
         FROM `marking_periods`
         WHERE `marking_period_id` = marking_period
             AND (
                 date BETWEEN `start_date` AND `end_date`
             )
     ) THEN RETURN FALSE;
     END IF;
 
     IF NOT EXISTS(
         SELECT *
         FROM `marking_periods`
         WHERE `parent_id` = marking_period
     ) THEN RETURN TRUE;
     END IF;
 
     IF NOT EXISTS(
         SELECT *
         FROM `marking_periods`
         WHERE `parent_id` = marking_period
             AND (
                 date BETWEEN `start_date` AND `end_date`
             )
     ) THEN RETURN FALSE;
     END IF;
 
     IF NOT EXISTS(
         SELECT *
         FROM `marking_periods`
         WHERE `grandparent_id` = marking_period
             AND `parent_id` = (
                 SELECT `marking_period_id`
                 FROM `marking_periods`
                 WHERE `parent_id` = marking_period
                     AND (
                         date BETWEEN `start_date` AND `end_date`
                     )
             )
     ) THEN RETURN TRUE;
     END IF;
 
     IF NOT EXISTS(
         SELECT *
         FROM `marking_periods`
         WHERE `grandparent_id` = marking_period
             AND `parent_id` = (
                 SELECT `marking_period_id`
                 FROM `marking_periods`
                 WHERE `parent_id` = marking_period
                     AND (
                         date BETWEEN `start_date` AND `end_date`
                     )
             )
             AND (
                 date BETWEEN `start_date` AND `end_date`
             )
     ) THEN RETURN FALSE;
     END IF;
 
     RETURN TRUE;
 END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `RE_CALC_GPA_MP` (`s_id` INT, `mp_id` INT, `sy` INT, `sch_id` INT) RETURNS INT(11)  BEGIN
   SELECT
     SUM(srcg.weighted_gp/s.reporting_gp_scale) AS sum_weighted_factors, 
     COUNT(*) AS count_weighted_factors,                        
     SUM(srcg.unweighted_gp/srcg.gp_scale) AS sum_unweighted_factors, 
     COUNT(*) AS count_unweighted_factors,
    IF(ISNULL(sum(srcg.unweighted_gp)),  (SUM(srcg.weighted_gp*srcg.credit_earned))/ sum(srcg.credit_attempted),
                       IF(ISNULL(sum(srcg.weighted_gp)), SUM(srcg.unweighted_gp*srcg.credit_earned)/sum(srcg.credit_attempted),
                          ( SUM(srcg.unweighted_gp*srcg.credit_attempted)+ SUM(srcg.weighted_gp*srcg.credit_earned))/sum(srcg.credit_attempted)
                         )
       ),
     
     SUM(srcg.weighted_gp*srcg.credit_earned)/(select sum(sg.credit_attempted) from student_report_card_grades sg where sg.marking_period_id=mp_id AND sg.student_id=s_id
                                                   AND sg.weighted_gp  IS NOT NULL  AND sg.unweighted_gp IS NULL GROUP BY sg.student_id, sg.marking_period_id) ,
     SUM(srcg.unweighted_gp*srcg.credit_earned)/ (select sum(sg.credit_attempted) from student_report_card_grades sg where sg.marking_period_id=mp_id AND sg.student_id=s_id
                                                      AND sg.unweighted_gp  IS NOT NULL  AND sg.weighted_gp IS NULL GROUP BY sg.student_id, sg.marking_period_id) ,
     eg.short_name
   INTO
     @sum_weighted_factors,
     @count_weighted_factors,
     @sum_unweighted_factors,
     @count_unweighted_factors,
     @gpa,
     @weighted_gpa,
     @unweighted_gpa,
     @grade_level_short
   FROM student_report_card_grades srcg
   INNER JOIN schools s ON s.id=srcg.school_id
   LEFT JOIN enroll_grade eg on eg.student_id=srcg.student_id AND eg.syear=srcg.syear AND eg.school_id=srcg.school_id
   WHERE srcg.marking_period_id=mp_id AND srcg.student_id=s_id AND srcg.gp_scale<>0 AND srcg.school_id=sch_id AND srcg.syear=sy AND srcg.marking_period_id NOT LIKE 'E%'
 AND (eg.START_DATE IS NULL OR eg.START_DATE='0000-00-00'  OR eg.START_DATE<=CURDATE()) AND (eg.END_DATE IS NULL OR eg.END_DATE='0000-00-00'  OR eg.END_DATE>=CURDATE())
   GROUP BY srcg.student_id,eg.short_name;
 
   /*IF EXISTS(SELECT NULL FROM student_mp_stats WHERE marking_period_id=mp_id AND student_id=s_id) THEN
     UPDATE student_mp_stats
     SET
       sum_weighted_factors=@sum_weighted_factors,
       count_weighted_factors=@count_weighted_factors,
       sum_unweighted_factors=@sum_unweighted_factors,
       count_unweighted_factors=@count_unweighted_factors
     WHERE marking_period_id=mp_id AND student_id=s_id;
   ELSE
     INSERT INTO student_mp_stats(student_id,marking_period_id,sum_weighted_factors,count_weighted_factors,
         sum_unweighted_factors,count_unweighted_factors,grade_level_short)
       VALUES(s_id,mp_id,@sum_weighted_factors,@count_weighted_factors,@sum_unweighted_factors,
         @count_unweighted_factors,@grade_level_short);
   END IF;
 
   UPDATE student_mp_stats g
     INNER JOIN (
 	SELECT s.student_id,
 		SUM(s.weighted_gp/sc.reporting_gp_scale)/COUNT(*) AS cum_weighted_factor,
 		SUM(s.unweighted_gp/s.gp_scale)/COUNT(*) AS cum_unweighted_factor
 	FROM student_report_card_grades s
 	INNER JOIN schools sc ON sc.id=s.school_id
 	LEFT JOIN course_periods p ON p.course_period_id=s.course_period_id
 	WHERE p.marking_period_id IS NULL OR p.marking_period_id=s.marking_period_id
 	GROUP BY student_id) gg ON gg.student_id=g.student_id
     SET g.cum_unweighted_factor=gg.cum_unweighted_factor, g.cum_weighted_factor=gg.cum_weighted_factor
     WHERE g.student_id=s_id;*/
 
   IF NOT EXISTS(SELECT NULL FROM student_gpa_calculated WHERE marking_period_id=mp_id AND student_id=s_id) THEN
     INSERT INTO student_mp_stats(student_id,marking_period_id)
       VALUES(s_id,mp_id);
   END IF;
 
   UPDATE student_gpa_calculated g
     INNER JOIN (
 	SELECT s.student_id,
 		SUM(s.unweighted_gp/s.gp_scale)/COUNT(*) AS cum_unweighted_factor
 	FROM student_report_card_grades s
 	INNER JOIN schools sc ON sc.id=s.school_id
 	LEFT JOIN course_periods p ON p.course_period_id=s.course_period_id
 	WHERE p.marking_period_id IS NULL OR p.marking_period_id=s.marking_period_id
 	GROUP BY student_id) gg ON gg.student_id=g.student_id
     SET g.cum_unweighted_factor=gg.cum_unweighted_factor
     WHERE g.student_id=s_id;
 
 IF EXISTS(SELECT student_id FROM student_gpa_calculated WHERE marking_period_id=mp_id AND student_id=s_id) THEN
     UPDATE student_gpa_calculated
     SET
       gpa            = @gpa,
       weighted_gpa   =@weighted_gpa,
       unweighted_gpa =@unweighted_gpa,
  	   grade_level_short =@grade_level_short
 
     WHERE marking_period_id=mp_id AND student_id=s_id;
   ELSE
         INSERT INTO student_gpa_calculated(student_id,marking_period_id,mp,gpa,weighted_gpa,unweighted_gpa,grade_level_short)
             VALUES(s_id,mp_id,mp_id,@gpa,@weighted_gpa,@unweighted_gpa,@grade_level_short  );
                    
 
    END IF;
 
   RETURN 0;
 END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `SET_CLASS_RANK_MP` (`mp_id` INT) RETURNS INT(11)  BEGIN
 
 DECLARE done INT DEFAULT 0;
 DECLARE marking_period_id INT;
 DECLARE student_id INT;
 DECLARE var_rank NUMERIC;
 
 declare cur1 cursor for
 select
   mp.marking_period_id,
   sgc.student_id,
  (select count(*)+1 
    from student_gpa_calculated sgc3
    where sgc3.gpa > sgc.gpa
      and sgc3.marking_period_id = mp.marking_period_id 
      and sgc3.student_id in (select distinct sgc2.student_id 
                                                 from student_gpa_calculated sgc2, student_enrollment se2
                                                 where sgc2.student_id = se2.student_id 
                                                 and sgc2.marking_period_id = mp.marking_period_id 
                                                 and se2.grade_id = se.grade_id
                                                 and se2.syear = se.syear
                                                 group by gpa
                                 )
   ) as var_rank
   from student_enrollment se, student_gpa_calculated sgc, marking_periods mp
   where se.student_id = sgc.student_id
     and sgc.marking_period_id = mp.marking_period_id
     and mp.marking_period_id = mp_id
     and se.syear = mp.syear
     and not sgc.gpa is null
   order by grade_id, var_rank;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;
 
 open cur1;
 fetch cur1 into marking_period_id,student_id,var_rank;
 
 while not done DO
 	update student_gpa_calculated sgc
 	  set
 	    class_rank = var_rank
 	where sgc.marking_period_id = marking_period_id
 	  and sgc.student_id = student_id;
 	fetch cur1 into marking_period_id,student_id,var_rank;
 END WHILE;
 CLOSE cur1;
 
 RETURN 1;
 END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `STUDENT_DISABLE` (`stu_id` INT) RETURNS INT(1)  BEGIN
 UPDATE students set is_disable ='Y' where (select end_date from student_enrollment where  student_id=stu_id ORDER BY id DESC LIMIT 1) IS NOT NULL AND (select end_date from student_enrollment where  student_id=stu_id ORDER BY id DESC LIMIT 1)< CURDATE() AND  student_id=stu_id;
 RETURN 1;
 END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `api_info`
--

CREATE TABLE `api_info` (
  `id` int(11) NOT NULL,
  `api_key` varchar(255) CHARACTER SET utf8 COLLATE utf8_general_ci NOT NULL,
  `api_secret` varchar(255) CHARACTER SET utf8 COLLATE utf8_general_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app`
--

CREATE TABLE `app` (
  `name` varchar(100) NOT NULL,
  `value` varchar(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `app`
--

INSERT INTO `app` (`name`, `value`) VALUES
('version', '9.2'),
('date', 'October 27, 2025'),
('build', '20250827001'),
('update', '0'),
('last_updated', 'October 27, 2025');

-- --------------------------------------------------------

--
-- Table structure for table `attendance_calendar`
--

CREATE TABLE `attendance_calendar` (
  `syear` decimal(4,0) NOT NULL,
  `school_id` decimal(10,0) NOT NULL,
  `school_date` date NOT NULL,
  `minutes` decimal(10,0) DEFAULT NULL,
  `block` varchar(10) DEFAULT NULL,
  `calendar_id` decimal(10,0) NOT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `attendance_calendar`
--

INSERT INTO `attendance_calendar` (`syear`, `school_id`, `school_date`, `minutes`, `block`, `calendar_id`, `last_updated`, `updated_by`) VALUES
(2025, 1, '2025-08-04', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-05', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-06', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-07', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-08', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-11', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-12', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-13', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-14', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-15', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-18', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-19', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-20', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-21', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-22', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-25', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-26', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-27', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-28', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-08-29', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-01', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-02', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-03', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-04', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-05', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-08', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-09', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-10', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-11', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-12', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-15', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-16', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-17', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-18', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-19', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-22', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-23', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-24', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-25', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-26', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-29', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-09-30', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-01', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-02', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-03', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-06', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-07', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-08', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-09', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-10', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-13', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-14', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-15', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-16', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-17', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-20', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-21', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-22', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-23', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-24', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-27', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-28', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-29', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-30', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-10-31', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-03', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-04', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-05', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-06', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-07', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-10', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-11', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-12', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-13', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-14', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-17', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-18', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-19', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-20', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-21', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-24', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-25', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-26', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-27', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-11-28', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-01', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-02', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-03', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-04', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-05', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-08', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-09', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-10', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-11', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-12', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-15', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-16', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-17', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-18', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-19', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-22', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-23', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-24', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-25', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-26', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-29', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-30', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2025-12-31', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-01', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-02', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-05', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-06', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-07', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-08', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-09', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-12', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-13', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-14', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-15', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-16', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-19', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-20', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-21', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-22', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-23', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-26', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-27', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-28', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-29', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-01-30', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-02', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-03', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-04', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-05', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-06', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-09', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-10', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-11', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-12', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-13', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-16', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-17', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-18', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-19', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-20', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-23', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-24', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-25', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-26', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-02-27', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-02', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-03', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-04', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-05', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-06', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-09', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-10', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-11', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-12', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-13', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-16', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-17', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-18', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-19', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-20', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-23', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-24', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-25', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-26', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-27', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-30', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-03-31', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-01', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-02', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-03', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-06', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-07', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-08', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-09', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-10', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-13', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-14', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-15', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-16', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-17', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-20', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-21', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-22', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-23', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-24', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-27', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-28', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-29', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-04-30', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-01', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-04', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-05', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-06', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-07', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-08', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-11', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-12', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-13', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-14', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-15', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-18', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-19', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-20', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-21', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-22', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-25', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-26', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-27', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-28', 999, NULL, 1, '2025-10-25 08:07:56', NULL),
(2025, 1, '2026-05-29', 999, NULL, 1, '2025-10-25 08:07:56', NULL);

--
-- Triggers `attendance_calendar`
--
DELIMITER $$
CREATE TRIGGER `attendance_calendar_updated_by_before_insert` BEFORE INSERT ON `attendance_calendar` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `attendance_calendar_updated_by_before_update` BEFORE UPDATE ON `attendance_calendar` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `td_cal_missing_attendance` AFTER DELETE ON `attendance_calendar` FOR EACH ROW DELETE mi.* FROM missing_attendance mi,course_periods cp WHERE mi.course_period_id=cp.course_period_id and cp.calendar_id=OLD.calendar_id AND mi.SCHOOL_DATE=OLD.school_date
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `ti_cal_missing_attendance` AFTER INSERT ON `attendance_calendar` FOR EACH ROW BEGIN
     DECLARE associations INT;
     SET associations = (SELECT COUNT(course_period_id) FROM `course_periods` WHERE calendar_id=NEW.calendar_id);
     IF associations>0 THEN
 	CALL ATTENDANCE_CALC_BY_DATE(NEW.school_date, NEW.syear,NEW.school_id);
     END IF;
 END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `attendance_codes`
--

CREATE TABLE `attendance_codes` (
  `id` int(8) NOT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `title` varchar(100) DEFAULT NULL,
  `short_name` varchar(10) DEFAULT NULL,
  `type` varchar(10) DEFAULT NULL,
  `state_code` varchar(1) DEFAULT NULL,
  `default_code` varchar(1) DEFAULT NULL,
  `table_name` decimal(10,0) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `attendance_codes`
--

INSERT INTO `attendance_codes` (`id`, `syear`, `school_id`, `title`, `short_name`, `type`, `state_code`, `default_code`, `table_name`, `sort_order`, `last_updated`, `updated_by`) VALUES
(1, 2025, 1, 'Present', 'P', 'teacher', 'P', 'Y', 0, 1, '2025-12-22 00:41:21', NULL),
(2, 2025, 1, 'Absent', 'A', 'teacher', 'A', NULL, 0, 2, '2025-12-22 00:41:21', NULL),
(3, 2025, 1, 'Tardy', 'T', 'teacher', 'H', NULL, 0, 3, '2025-12-22 00:41:21', NULL),
(4, 2025, 1, 'Late', 'L', 'teacher', 'P', NULL, 0, 4, '2025-12-22 00:41:21', NULL);

--
-- Triggers `attendance_codes`
--
DELIMITER $$
CREATE TRIGGER `attendance_codes_updated_by_before_insert` BEFORE INSERT ON `attendance_codes` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `attendance_codes_updated_by_before_update` BEFORE UPDATE ON `attendance_codes` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `attendance_code_categories`
--

CREATE TABLE `attendance_code_categories` (
  `id` int(8) NOT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `title` varchar(255) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `attendance_code_categories`
--
DELIMITER $$
CREATE TRIGGER `attendance_code_categories_updated_by_before_insert` BEFORE INSERT ON `attendance_code_categories` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `attendance_code_categories_updated_by_before_update` BEFORE UPDATE ON `attendance_code_categories` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `attendance_completed`
--

CREATE TABLE `attendance_completed` (
  `staff_id` decimal(10,0) NOT NULL,
  `school_date` date NOT NULL,
  `period_id` decimal(10,0) NOT NULL,
  `course_period_id` int(11) NOT NULL,
  `cpv_id` int(11) NOT NULL,
  `substitute_staff_id` decimal(10,0) DEFAULT NULL,
  `is_taken_by_substitute_staff` char(1) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `attendance_completed`
--

INSERT INTO `attendance_completed` (`staff_id`, `school_date`, `period_id`, `course_period_id`, `cpv_id`, `substitute_staff_id`, `is_taken_by_substitute_staff`, `last_updated`, `updated_by`) VALUES
(5, '2025-10-22', 1, 1, 1, NULL, NULL, '2025-10-27 06:56:32', NULL),
(5, '2025-10-13', 1, 1, 1, NULL, NULL, '2025-10-27 06:56:43', NULL),
(5, '2025-10-27', 1, 1, 1, NULL, NULL, '2025-10-27 08:10:09', NULL),
(5, '2025-08-11', 1, 1, 1, NULL, NULL, '2025-10-27 08:10:28', NULL),
(5, '2025-08-20', 1, 1, 1, NULL, NULL, '2025-10-27 08:10:35', NULL),
(5, '2025-08-18', 1, 1, 1, NULL, NULL, '2025-10-27 08:10:41', NULL),
(5, '2025-09-01', 1, 1, 1, NULL, NULL, '2025-10-27 08:10:48', NULL),
(5, '2025-08-04', 1, 1, 1, NULL, NULL, '2026-01-23 05:23:30', '5'),
(5, '2026-01-23', 8, 4, 4, NULL, NULL, '2026-01-23 05:38:22', '5'),
(6, '2026-02-18', 4, 3, 3, NULL, NULL, '2026-02-18 11:21:22', NULL),
(6, '2026-02-18', 6, 5, 5, NULL, NULL, '2026-02-18 15:44:09', NULL),
(6, '2026-02-27', 6, 5, 5, NULL, NULL, '2026-02-27 06:35:51', NULL),
(6, '2026-04-27', 6, 5, 5, NULL, NULL, '2026-04-27 15:01:13', NULL);

--
-- Triggers `attendance_completed`
--
DELIMITER $$
CREATE TRIGGER `attendance_completed_updated_by_before_insert` BEFORE INSERT ON `attendance_completed` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `attendance_completed_updated_by_before_update` BEFORE UPDATE ON `attendance_completed` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `attendance_day`
--

CREATE TABLE `attendance_day` (
  `student_id` decimal(10,0) NOT NULL,
  `school_date` date NOT NULL,
  `minutes_present` decimal(10,0) DEFAULT NULL,
  `state_value` decimal(2,1) DEFAULT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `marking_period_id` int(11) DEFAULT NULL,
  `comment` varchar(255) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `attendance_day`
--

INSERT INTO `attendance_day` (`student_id`, `school_date`, `minutes_present`, `state_value`, `syear`, `marking_period_id`, `comment`, `last_updated`, `updated_by`) VALUES
(1, '2025-08-04', 15, 1.0, 2025, 14, NULL, '2026-01-23 05:23:30', '5'),
(1, '2025-08-11', 15, 1.0, 2025, 12, NULL, '2025-10-27 08:10:28', NULL),
(1, '2025-08-18', 8, 1.0, 2025, 12, NULL, '2025-10-27 08:10:41', NULL),
(1, '2025-08-20', 0, 0.0, 2025, 12, NULL, '2025-10-27 08:10:35', NULL),
(1, '2025-09-01', 15, 1.0, 2025, 12, NULL, '2025-10-27 08:10:48', NULL),
(1, '2025-10-13', 0, 0.0, 2025, 12, NULL, '2025-10-27 06:56:43', NULL),
(1, '2025-10-22', 15, 1.0, 2025, 12, NULL, '2025-10-27 06:56:32', NULL),
(1, '2025-10-27', 15, 1.0, 2025, 12, NULL, '2025-10-27 08:10:09', NULL),
(2, '2025-08-04', 15, 1.0, 2025, 14, NULL, '2026-01-23 05:23:30', '5'),
(3, '2025-08-04', 15, 1.0, 2025, 14, NULL, '2026-01-23 05:23:30', '5'),
(3, '2026-01-23', 50, 1.0, 2025, 16, NULL, '2026-01-23 05:38:22', '5'),
(7, '2026-01-23', 50, 1.0, 2025, 16, NULL, '2026-01-23 05:38:22', '5');

--
-- Triggers `attendance_day`
--
DELIMITER $$
CREATE TRIGGER `attendance_day_updated_by_before_insert` BEFORE INSERT ON `attendance_day` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `attendance_day_updated_by_before_update` BEFORE UPDATE ON `attendance_day` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `attendance_period`
--

CREATE TABLE `attendance_period` (
  `student_id` decimal(10,0) NOT NULL,
  `school_date` date NOT NULL,
  `period_id` decimal(10,0) NOT NULL,
  `attendance_code` decimal(10,0) DEFAULT NULL,
  `attendance_teacher_code` decimal(10,0) DEFAULT NULL,
  `attendance_reason` varchar(100) DEFAULT NULL,
  `admin` varchar(1) DEFAULT NULL,
  `course_period_id` decimal(10,0) NOT NULL,
  `marking_period_id` int(11) DEFAULT NULL,
  `comment` varchar(100) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `attendance_period`
--

INSERT INTO `attendance_period` (`student_id`, `school_date`, `period_id`, `attendance_code`, `attendance_teacher_code`, `attendance_reason`, `admin`, `course_period_id`, `marking_period_id`, `comment`, `last_updated`, `updated_by`) VALUES
(1, '2025-08-04', 1, 1, 1, NULL, NULL, 1, 14, NULL, '2026-01-23 05:23:30', '5'),
(1, '2025-08-11', 1, 1, 1, NULL, NULL, 1, 12, NULL, '2025-10-27 08:10:28', NULL),
(1, '2025-08-18', 1, 3, 3, NULL, NULL, 1, 12, NULL, '2025-10-27 08:10:41', NULL),
(1, '2025-08-20', 1, 2, 2, NULL, NULL, 1, 12, NULL, '2025-10-27 08:10:35', NULL),
(1, '2025-09-01', 1, 1, 1, NULL, NULL, 1, 12, NULL, '2025-10-27 08:10:48', NULL),
(1, '2025-10-13', 1, 2, 2, NULL, NULL, 1, 12, NULL, '2025-10-27 06:56:43', NULL),
(1, '2025-10-22', 1, 1, 1, NULL, NULL, 1, 12, NULL, '2025-10-27 06:56:32', NULL),
(1, '2025-10-27', 1, 4, 4, NULL, NULL, 1, 12, NULL, '2025-10-27 08:10:09', NULL),
(1, '2026-02-18', 4, 0, NULL, '', 'N', 3, NULL, '', '2026-02-18 11:21:21', NULL),
(1, '2026-02-18', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-18 15:44:09', NULL),
(1, '2026-02-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-27 06:35:51', NULL),
(1, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL),
(2, '2025-08-04', 1, 1, 1, NULL, NULL, 1, 14, NULL, '2026-01-23 05:23:30', '5'),
(2, '2026-02-18', 4, 0, NULL, '', 'N', 3, NULL, '', '2026-02-18 11:21:22', NULL),
(2, '2026-02-18', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-18 15:44:09', NULL),
(2, '2026-02-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-27 06:35:51', NULL),
(2, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL),
(3, '2025-08-04', 1, 1, 1, NULL, NULL, 1, 14, NULL, '2026-01-23 05:23:30', '5'),
(3, '2026-01-23', 8, 1, 1, NULL, NULL, 4, 16, NULL, '2026-01-23 05:38:22', '5'),
(3, '2026-02-18', 4, 0, NULL, '', 'N', 3, NULL, '', '2026-02-18 11:21:22', NULL),
(3, '2026-02-18', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-18 15:44:09', NULL),
(3, '2026-02-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-27 06:35:51', NULL),
(3, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL),
(4, '2026-02-18', 4, 0, NULL, '', 'N', 3, NULL, '', '2026-02-18 11:21:22', NULL),
(4, '2026-02-18', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-18 15:44:09', NULL),
(4, '2026-02-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-27 06:35:51', NULL),
(4, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL),
(5, '2026-02-18', 4, 0, NULL, '', 'N', 3, NULL, '', '2026-02-18 11:21:22', NULL),
(5, '2026-02-18', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-18 15:44:09', NULL),
(5, '2026-02-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-27 06:35:51', NULL),
(5, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL),
(6, '2026-02-18', 4, 0, NULL, '', 'N', 3, NULL, '', '2026-02-18 11:21:22', NULL),
(6, '2026-02-18', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-18 15:44:09', NULL),
(6, '2026-02-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-27 06:35:51', NULL),
(6, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL),
(7, '2026-01-23', 8, 1, 1, NULL, NULL, 4, 16, NULL, '2026-01-23 05:38:22', '5'),
(7, '2026-02-18', 4, 0, NULL, '', 'N', 3, NULL, '', '2026-02-18 11:21:22', NULL),
(7, '2026-02-18', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-18 15:44:09', NULL),
(7, '2026-02-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-27 06:35:51', NULL),
(7, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL),
(8, '2026-02-18', 4, 0, NULL, '', 'N', 3, NULL, '', '2026-02-18 11:21:22', NULL),
(8, '2026-02-18', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-18 15:44:09', NULL),
(8, '2026-02-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-27 06:35:51', NULL),
(8, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL),
(9, '2026-02-18', 4, 0, NULL, '', 'N', 3, NULL, '', '2026-02-18 11:21:22', NULL),
(9, '2026-02-18', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-18 15:44:09', NULL),
(9, '2026-02-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-27 06:35:51', NULL),
(9, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL),
(10, '2026-02-18', 4, 0, NULL, '', 'N', 3, NULL, '', '2026-02-18 11:21:22', NULL),
(10, '2026-02-18', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-18 15:44:09', NULL),
(10, '2026-02-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-27 06:35:51', NULL),
(10, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL),
(11, '2026-02-18', 4, 0, NULL, '', 'N', 3, NULL, '', '2026-02-18 11:21:22', NULL),
(11, '2026-02-18', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-18 15:44:09', NULL),
(11, '2026-02-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-27 06:35:51', NULL),
(11, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL),
(12, '2026-02-18', 4, 0, NULL, '', 'N', 3, NULL, '', '2026-02-18 11:21:22', NULL),
(12, '2026-02-18', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-18 15:44:09', NULL),
(12, '2026-02-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-27 06:35:51', NULL),
(12, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL),
(13, '2026-02-18', 4, 0, NULL, '', 'N', 3, NULL, '', '2026-02-18 11:21:22', NULL),
(13, '2026-02-18', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-18 15:44:09', NULL),
(13, '2026-02-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-27 06:35:51', NULL),
(13, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL),
(14, '2026-02-18', 4, 0, NULL, '', 'N', 3, NULL, '', '2026-02-18 11:21:22', NULL),
(14, '2026-02-18', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-18 15:44:09', NULL),
(14, '2026-02-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-27 06:35:51', NULL),
(14, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL),
(15, '2026-02-18', 4, 0, NULL, '', 'N', 3, NULL, '', '2026-02-18 11:21:22', NULL),
(15, '2026-02-18', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-18 15:44:09', NULL),
(15, '2026-02-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-02-27 06:35:51', NULL),
(15, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL),
(20, '2026-04-27', 6, 0, NULL, '', 'N', 5, NULL, '', '2026-04-27 15:01:13', NULL);

--
-- Triggers `attendance_period`
--
DELIMITER $$
CREATE TRIGGER `attendance_period_updated_by_before_insert` BEFORE INSERT ON `attendance_period` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `attendance_period_updated_by_before_update` BEFORE UPDATE ON `attendance_period` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `calendar_events`
--

CREATE TABLE `calendar_events` (
  `id` int(8) NOT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `calendar_id` decimal(10,0) DEFAULT NULL,
  `school_date` date DEFAULT NULL,
  `title` varchar(50) DEFAULT NULL,
  `description` text DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `calendar_events`
--
DELIMITER $$
CREATE TRIGGER `calendar_events_updated_by_before_insert` BEFORE INSERT ON `calendar_events` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `calendar_events_updated_by_before_update` BEFORE UPDATE ON `calendar_events` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `calendar_events_visibility`
--

CREATE TABLE `calendar_events_visibility` (
  `calendar_id` int(11) NOT NULL,
  `profile_id` int(11) DEFAULT NULL,
  `profile` varchar(50) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `calendar_events_visibility`
--

INSERT INTO `calendar_events_visibility` (`calendar_id`, `profile_id`, `profile`, `last_updated`, `updated_by`) VALUES
(1, NULL, 'admin', '2025-10-25 08:08:09', NULL),
(1, NULL, 'teacher', '2025-10-25 08:08:09', NULL),
(1, NULL, 'parent', '2025-10-25 08:08:09', NULL),
(1, 0, NULL, '2025-10-25 08:08:09', NULL),
(1, 1, NULL, '2025-10-25 08:08:09', NULL),
(1, 2, NULL, '2025-10-25 08:08:09', NULL),
(1, 3, NULL, '2025-10-25 08:08:09', NULL),
(1, 4, NULL, '2025-10-25 08:08:09', NULL),
(1, 5, NULL, '2025-10-25 08:08:09', NULL);

--
-- Triggers `calendar_events_visibility`
--
DELIMITER $$
CREATE TRIGGER `calendar_events_visibility_updated_by_before_insert` BEFORE INSERT ON `calendar_events_visibility` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `calendar_events_visibility_updated_by_before_update` BEFORE UPDATE ON `calendar_events_visibility` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `courses`
--

CREATE TABLE `courses` (
  `syear` decimal(4,0) NOT NULL,
  `course_id` int(8) NOT NULL,
  `subject_id` decimal(10,0) NOT NULL,
  `school_id` decimal(10,0) NOT NULL,
  `grade_level` decimal(10,0) DEFAULT NULL,
  `title` varchar(100) DEFAULT NULL,
  `short_name` varchar(25) DEFAULT NULL,
  `rollover_id` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `courses`
--

INSERT INTO `courses` (`syear`, `course_id`, `subject_id`, `school_id`, `grade_level`, `title`, `short_name`, `rollover_id`, `last_updated`, `updated_by`) VALUES
(2025, 1, 1, 1, NULL, 'Attendance All', 'ATTN001', NULL, '2025-10-24 18:00:00', NULL),
(2025, 2, 2, 1, NULL, 'Reading', 'READ001', NULL, '2025-10-24 18:00:00', NULL),
(2025, 3, 2, 1, NULL, 'Writing', 'WRT002', NULL, '2025-10-24 18:00:00', NULL),
(2025, 4, 3, 1, NULL, 'Algebra ll', 'ALG02', NULL, '2025-10-24 18:00:00', NULL),
(2025, 5, 3, 1, NULL, 'Geometry', 'GEOM1', NULL, '2025-10-24 18:00:00', NULL),
(2025, 6, 4, 1, NULL, 'Biology', 'BIO 101', NULL, '2025-10-24 18:00:00', NULL),
(2025, 7, 4, 1, NULL, 'Chemistry', 'CHEM 101', NULL, '2025-10-24 18:00:00', NULL),
(2025, 8, 4, 1, NULL, 'Physics', 'PHY 101', NULL, '2025-10-24 18:00:00', NULL),
(2025, 9, 5, 1, NULL, 'Geography', 'GEOG001', NULL, '2025-10-24 18:00:00', NULL),
(2025, 10, 5, 1, NULL, 'History', 'HIST001', NULL, '2025-10-24 18:00:00', NULL),
(2025, 11, 6, 1, 2, 'English', 'English', NULL, '2026-01-23 05:32:46', '1'),
(2025, 12, 0, 1, NULL, 'AutoTest Course 1772103096564', '2103096564', NULL, '2026-02-26 10:51:36', NULL),
(2025, 13, 0, 1, NULL, 'AutoTest Course 1772103303334', '2103303334', NULL, '2026-02-26 10:55:03', NULL),
(2025, 14, 0, 1, NULL, 'AutoTest Course 1772103964508', '2103964508', NULL, '2026-02-26 11:06:04', NULL),
(2025, 15, 0, 1, NULL, 'AutoTest Course 1772183670175', '2183670175', NULL, '2026-02-27 09:14:30', NULL),
(2025, 16, 0, 1, NULL, 'AutoTest Course 1772186122109', '2186122109', NULL, '2026-02-27 09:55:22', NULL),
(2025, 17, 0, 1, NULL, 'AutoTest Course 1772190321442', '2190321442', NULL, '2026-02-27 11:05:21', NULL),
(2025, 18, 0, 1, NULL, 'AutoTest Course 1772190983670', '2190983670', NULL, '2026-02-27 11:16:23', NULL),
(2025, 19, 0, 1, NULL, 'AutoTest Course 1772191423238', '2191423238', NULL, '2026-02-27 11:23:43', NULL),
(2025, 20, 0, 1, NULL, 'AutoTest Course 1772192064906', '2192064906', NULL, '2026-02-27 11:34:24', NULL),
(2025, 21, 0, 1, NULL, 'AutoTest Course 1772212512476', '2212512476', NULL, '2026-02-27 17:15:12', NULL),
(2025, 22, 0, 1, NULL, 'AutoTest Course 1772213387000', '2213387000', NULL, '2026-02-27 17:29:47', NULL),
(2025, 23, 0, 1, NULL, 'AutoTest Course 1772213969848', '2213969848', NULL, '2026-02-27 17:39:29', NULL),
(2025, 24, 0, 1, NULL, 'AutoTest Course 1772214995721', '2214995721', NULL, '2026-02-27 17:56:35', NULL),
(2025, 25, 0, 1, NULL, 'AutoTest Course 1772215349610', '2215349610', NULL, '2026-02-27 18:02:29', NULL),
(2025, 26, 0, 1, NULL, 'AutoTest Course 1772259235323', '2259235323', NULL, '2026-02-28 06:13:55', NULL),
(2025, 27, 0, 1, NULL, 'AutoTest Course 1772260181819', '2260181819', NULL, '2026-02-28 06:29:41', NULL),
(2025, 28, 0, 1, NULL, 'AutoTest Course 1772260607329', '2260607329', NULL, '2026-02-28 06:36:47', NULL),
(2025, 29, 0, 1, NULL, 'AutoTest Course 1772270181743', '2270181743', NULL, '2026-02-28 09:16:21', NULL),
(2025, 30, 0, 1, NULL, 'AutoTest Course 1772273320607', '2273320607', NULL, '2026-02-28 10:08:40', NULL),
(2025, 31, 0, 1, NULL, 'AutoTest Course 1772275785282', '2275785282', NULL, '2026-02-28 10:49:45', NULL),
(2025, 32, 0, 1, NULL, 'AutoTest Course 1772287320848', '2287320848', NULL, '2026-02-28 14:02:00', NULL),
(2025, 33, 0, 1, NULL, 'AutoTest Course 1772852831124', '2852831124', NULL, '2026-03-07 03:07:11', NULL);

--
-- Triggers `courses`
--
DELIMITER $$
CREATE TRIGGER `courses_updated_by_before_insert` BEFORE INSERT ON `courses` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `courses_updated_by_before_update` BEFORE UPDATE ON `courses` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Stand-in structure for view `course_details`
-- (See below for the actual view)
--
CREATE TABLE `course_details` (
`school_id` decimal(10,0)
,`syear` int(4)
,`marking_period_id` int(11)
,`subject_id` decimal(10,0)
,`course_id` decimal(10,0)
,`course_period_id` int(11)
,`teacher_id` int(11)
,`secondary_teacher_id` int(11)
,`course_title` varchar(100)
,`cp_title` varchar(100)
,`grade_scale_id` int(11)
,`mp` varchar(3)
,`credits` decimal(10,3)
,`begin_date` date
,`end_date` date
);

-- --------------------------------------------------------

--
-- Table structure for table `course_periods`
--

CREATE TABLE `course_periods` (
  `syear` int(4) NOT NULL,
  `school_id` decimal(10,0) NOT NULL,
  `course_period_id` int(11) NOT NULL,
  `course_id` decimal(10,0) NOT NULL,
  `course_weight` varchar(10) DEFAULT NULL,
  `title` varchar(100) DEFAULT NULL,
  `short_name` text DEFAULT NULL,
  `mp` varchar(3) DEFAULT NULL,
  `marking_period_id` int(11) DEFAULT NULL,
  `begin_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL,
  `teacher_id` int(11) DEFAULT NULL,
  `secondary_teacher_id` int(11) DEFAULT NULL,
  `total_seats` int(11) DEFAULT NULL,
  `filled_seats` decimal(10,0) NOT NULL DEFAULT 0,
  `does_honor_roll` varchar(1) DEFAULT NULL,
  `does_class_rank` varchar(1) DEFAULT NULL,
  `gender_restriction` varchar(1) DEFAULT NULL,
  `house_restriction` varchar(1) DEFAULT NULL,
  `availability` int(11) DEFAULT NULL,
  `parent_id` int(11) DEFAULT NULL,
  `calendar_id` int(11) DEFAULT NULL,
  `half_day` varchar(1) DEFAULT NULL,
  `does_breakoff` varchar(1) DEFAULT NULL,
  `rollover_id` int(11) DEFAULT NULL,
  `grade_scale_id` int(11) DEFAULT NULL,
  `credits` decimal(10,3) DEFAULT NULL,
  `schedule_type` enum('FIXED','VARIABLE','BLOCKED') DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `modified_by` int(11) NOT NULL,
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `course_periods`
--

INSERT INTO `course_periods` (`syear`, `school_id`, `course_period_id`, `course_id`, `course_weight`, `title`, `short_name`, `mp`, `marking_period_id`, `begin_date`, `end_date`, `teacher_id`, `secondary_teacher_id`, `total_seats`, `filled_seats`, `does_honor_roll`, `does_class_rank`, `gender_restriction`, `house_restriction`, `availability`, `parent_id`, `calendar_id`, `half_day`, `does_breakoff`, `rollover_id`, `grade_scale_id`, `credits`, `schedule_type`, `last_updated`, `modified_by`, `updated_by`) VALUES
(2025, 1, 1, 1, NULL, 'Attendance - 001 - Rudyard  Kipling', 'Attendance - 001', 'FY', 1, '2025-08-04', '2026-05-29', 5, NULL, 15, 3, NULL, NULL, 'N', NULL, NULL, 1, 1, NULL, NULL, NULL, 1, 3.000, 'FIXED', '2026-01-23 05:27:19', 1, '1'),
(2025, 1, 2, 2, NULL, 'SEM1 - English-001 - Rudyard  Kipling', 'English-001', 'SEM', 12, '2025-08-04', '2025-12-19', 5, NULL, 15, 0, NULL, NULL, 'N', NULL, NULL, 2, 1, NULL, NULL, NULL, 1, NULL, 'FIXED', '2026-01-23 05:03:06', 1, '1'),
(2025, 1, 3, 3, NULL, 'Essay - Charles  Dickens', 'Essay', 'FY', 1, '2025-08-04', '2026-05-29', 6, NULL, 15, 15, NULL, NULL, 'N', NULL, NULL, 3, 1, NULL, NULL, NULL, 1, NULL, 'FIXED', '2026-02-18 08:32:33', 1, '1'),
(2025, 1, 4, 4, NULL, 'Linear Equations - Rudyard  Kipling', 'Linear Equations', 'FY', 1, '2025-08-04', '2026-05-29', 5, NULL, 15, 2, NULL, NULL, 'N', NULL, NULL, 4, 1, NULL, NULL, NULL, 1, NULL, 'VARIABLE', '2026-01-23 05:34:15', 1, '1'),
(2025, 1, 5, 11, NULL, 'English - Charles  Dickens', 'English', 'FY', 1, '2025-08-04', '2026-05-29', 6, NULL, 25, 16, NULL, NULL, 'N', NULL, NULL, 5, 1, NULL, NULL, NULL, 1, 20.000, 'FIXED', '2026-03-07 03:35:34', 1, '1'),
(2025, 1, 6, 13, NULL, 'AutoTest Course 1772103303334 - TBD', '2103303334', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-26 10:55:03', 1, NULL),
(2025, 1, 7, 14, NULL, 'AutoTest Course 1772103964508 - TBD', '2103964508', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-26 11:06:04', 1, NULL),
(2025, 1, 8, 15, NULL, 'AutoTest Course 1772183670175 - TBD', '2183670175', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-27 09:14:30', 1, NULL),
(2025, 1, 9, 16, NULL, 'AutoTest Course 1772186122109 - TBD', '2186122109', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-27 09:55:22', 1, NULL),
(2025, 1, 10, 17, NULL, 'AutoTest Course 1772190321442 - TBD', '2190321442', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-27 11:05:21', 1, NULL),
(2025, 1, 11, 18, NULL, 'AutoTest Course 1772190983670 - TBD', '2190983670', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-27 11:16:23', 1, NULL),
(2025, 1, 12, 19, NULL, 'AutoTest Course 1772191423238 - TBD', '2191423238', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-27 11:23:43', 1, NULL),
(2025, 1, 13, 20, NULL, 'AutoTest Course 1772192064906 - TBD', '2192064906', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-27 11:34:24', 1, NULL),
(2025, 1, 14, 21, NULL, 'AutoTest Course 1772212512476 - TBD', '2212512476', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-27 17:15:12', 1, NULL),
(2025, 1, 15, 22, NULL, 'AutoTest Course 1772213387000 - TBD', '2213387000', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-27 17:29:47', 1, NULL),
(2025, 1, 16, 23, NULL, 'AutoTest Course 1772213969848 - TBD', '2213969848', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-27 17:39:29', 1, NULL),
(2025, 1, 17, 24, NULL, 'AutoTest Course 1772214995721 - TBD', '2214995721', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-27 17:56:35', 1, NULL),
(2025, 1, 18, 25, NULL, 'AutoTest Course 1772215349610 - TBD', '2215349610', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-27 18:02:29', 1, NULL),
(2025, 1, 19, 26, NULL, 'AutoTest Course 1772259235323 - TBD', '2259235323', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-28 06:13:55', 1, NULL),
(2025, 1, 20, 27, NULL, 'AutoTest Course 1772260181819 - TBD', '2260181819', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-28 06:29:41', 1, NULL),
(2025, 1, 21, 28, NULL, 'AutoTest Course 1772260607329 - TBD', '2260607329', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-28 06:36:47', 1, NULL),
(2025, 1, 22, 29, NULL, 'AutoTest Course 1772270181743 - TBD', '2270181743', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-28 09:16:21', 1, NULL),
(2025, 1, 23, 30, NULL, 'AutoTest Course 1772273320607 - TBD', '2273320607', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-28 10:08:40', 1, NULL),
(2025, 1, 24, 31, NULL, 'AutoTest Course 1772275785282 - TBD', '2275785282', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-28 10:49:45', 1, NULL),
(2025, 1, 25, 32, NULL, 'AutoTest Course 1772287320848 - TBD', '2287320848', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-02-28 14:02:00', 1, NULL),
(2025, 1, 26, 33, NULL, 'AutoTest Course 1772852831124 - TBD', '2852831124', NULL, NULL, '2025-08-04', '2026-05-29', 1, NULL, 30, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'FIXED', '2026-03-07 03:07:11', 1, NULL);

--
-- Triggers `course_periods`
--
DELIMITER $$
CREATE TRIGGER `course_periods_updated_by_before_insert` BEFORE INSERT ON `course_periods` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `course_periods_updated_by_before_update` BEFORE UPDATE ON `course_periods` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `td_course_periods` AFTER DELETE ON `course_periods` FOR EACH ROW BEGIN
 	DELETE FROM course_period_var WHERE course_period_id=OLD.course_period_id;
 END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `tu_course_periods` AFTER UPDATE ON `course_periods` FOR EACH ROW BEGIN
 	CALL ATTENDANCE_CALC(NEW.course_period_id);
 END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `course_period_var`
--

CREATE TABLE `course_period_var` (
  `id` int(11) NOT NULL,
  `course_period_id` int(11) NOT NULL,
  `days` varchar(7) DEFAULT NULL,
  `course_period_date` date DEFAULT NULL,
  `period_id` int(11) NOT NULL,
  `start_time` time DEFAULT NULL,
  `end_time` time DEFAULT NULL,
  `room_id` int(11) NOT NULL,
  `does_attendance` varchar(1) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `course_period_var`
--

INSERT INTO `course_period_var` (`id`, `course_period_id`, `days`, `course_period_date`, `period_id`, `start_time`, `end_time`, `room_id`, `does_attendance`, `last_updated`, `updated_by`) VALUES
(1, 1, 'MW', NULL, 1, '08:00:00', '08:15:00', 7, 'Y', '2025-10-25 14:42:12', NULL),
(2, 2, 'MH', NULL, 3, '09:30:00', '10:20:00', 1, NULL, '2026-01-23 05:29:41', '1'),
(3, 3, 'TW', NULL, 4, '10:30:00', '11:20:00', 2, 'Y', '2026-02-18 08:31:52', '1'),
(4, 4, 'F', NULL, 8, '14:00:00', '14:50:00', 5, 'Y', '2026-01-23 05:34:14', '1'),
(5, 5, 'MTWHF', NULL, 6, '12:00:00', '12:50:00', 7, 'Y', '2026-02-18 08:34:38', '1');

--
-- Triggers `course_period_var`
--
DELIMITER $$
CREATE TRIGGER `course_period_var_updated_by_before_insert` BEFORE INSERT ON `course_period_var` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `course_period_var_updated_by_before_update` BEFORE UPDATE ON `course_period_var` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `td_course_period_var` AFTER DELETE ON `course_period_var` FOR EACH ROW CALL ATTENDANCE_CALC(OLD.course_period_id)
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `ti_course_period_var` AFTER INSERT ON `course_period_var` FOR EACH ROW CALL ATTENDANCE_CALC(NEW.course_period_id)
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `tu_course_period_var` AFTER UPDATE ON `course_period_var` FOR EACH ROW CALL ATTENDANCE_CALC(NEW.course_period_id)
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `course_subjects`
--

CREATE TABLE `course_subjects` (
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `subject_id` int(8) NOT NULL,
  `title` text DEFAULT NULL,
  `short_name` text DEFAULT NULL,
  `rollover_id` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `course_subjects`
--

INSERT INTO `course_subjects` (`syear`, `school_id`, `subject_id`, `title`, `short_name`, `rollover_id`, `last_updated`, `updated_by`) VALUES
(2025, 1, 1, 'Attendance Tracking', NULL, NULL, '2025-10-24 18:00:00', NULL),
(2025, 1, 2, 'Language Arts', NULL, NULL, '2025-10-24 18:00:00', NULL),
(2025, 1, 3, 'Mathematics', NULL, NULL, '2025-10-24 18:00:00', NULL),
(2025, 1, 4, 'Science', NULL, NULL, '2025-10-24 18:00:00', NULL),
(2025, 1, 5, 'Social Studies', NULL, NULL, '2025-10-24 18:00:00', NULL),
(2025, 1, 6, 'English', NULL, NULL, '2026-01-23 05:32:31', '1');

--
-- Triggers `course_subjects`
--
DELIMITER $$
CREATE TRIGGER `course_subjects_updated_by_before_insert` BEFORE INSERT ON `course_subjects` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `course_subjects_updated_by_before_update` BEFORE UPDATE ON `course_subjects` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `custom_fields`
--

CREATE TABLE `custom_fields` (
  `id` int(8) NOT NULL,
  `type` varchar(10) DEFAULT NULL,
  `search` varchar(1) DEFAULT NULL,
  `title` varchar(30) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `select_options` varchar(10000) DEFAULT NULL,
  `category_id` decimal(10,0) DEFAULT NULL,
  `system_field` char(1) DEFAULT NULL,
  `required` varchar(1) DEFAULT NULL,
  `default_selection` varchar(255) DEFAULT NULL,
  `hide` varchar(1) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `custom_fields`
--
DELIMITER $$
CREATE TRIGGER `custom_fields_updated_by_before_insert` BEFORE INSERT ON `custom_fields` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `custom_fields_updated_by_before_update` BEFORE UPDATE ON `custom_fields` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `device_info`
--

CREATE TABLE `device_info` (
  `id` int(11) NOT NULL,
  `user_id` int(11) NOT NULL,
  `profile_id` int(11) NOT NULL,
  `device_type` varchar(255) CHARACTER SET utf8 COLLATE utf8_general_ci NOT NULL,
  `device_token` longtext CHARACTER SET utf8 COLLATE utf8_general_ci NOT NULL,
  `device_id` longtext CHARACTER SET utf8 COLLATE utf8_general_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Table structure for table `eligibility`
--

CREATE TABLE `eligibility` (
  `student_id` decimal(10,0) DEFAULT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `school_date` date DEFAULT NULL,
  `period_id` decimal(10,0) DEFAULT NULL,
  `eligibility_code` varchar(20) DEFAULT NULL,
  `course_period_id` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `eligibility`
--
DELIMITER $$
CREATE TRIGGER `eligibility_updated_by_before_insert` BEFORE INSERT ON `eligibility` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `eligibility_updated_by_before_update` BEFORE UPDATE ON `eligibility` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `eligibility_activities`
--

CREATE TABLE `eligibility_activities` (
  `id` int(8) NOT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `title` varchar(100) DEFAULT NULL,
  `start_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `eligibility_activities`
--
DELIMITER $$
CREATE TRIGGER `eligibility_activities_updated_by_before_insert` BEFORE INSERT ON `eligibility_activities` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `eligibility_activities_updated_by_before_update` BEFORE UPDATE ON `eligibility_activities` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `eligibility_completed`
--

CREATE TABLE `eligibility_completed` (
  `staff_id` decimal(10,0) NOT NULL,
  `school_date` date NOT NULL,
  `period_id` decimal(10,0) NOT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `eligibility_completed`
--
DELIMITER $$
CREATE TRIGGER `eligibility_completed_updated_by_before_insert` BEFORE INSERT ON `eligibility_completed` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `eligibility_completed_updated_by_before_update` BEFORE UPDATE ON `eligibility_completed` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Stand-in structure for view `enroll_grade`
-- (See below for the actual view)
--
CREATE TABLE `enroll_grade` (
`id` int(8)
,`syear` decimal(4,0)
,`school_id` decimal(10,0)
,`student_id` decimal(10,0)
,`start_date` date
,`end_date` date
,`short_name` varchar(5)
,`title` varchar(50)
);

-- --------------------------------------------------------

--
-- Table structure for table `ethnicity`
--

CREATE TABLE `ethnicity` (
  `ethnicity_id` int(8) NOT NULL,
  `ethnicity_name` varchar(255) NOT NULL,
  `sort_order` int(8) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `ethnicity`
--

INSERT INTO `ethnicity` (`ethnicity_id`, `ethnicity_name`, `sort_order`, `last_updated`, `updated_by`) VALUES
(1, 'White, Non-Hispanic', 1, '0000-00-00 00:00:00', NULL),
(2, 'Black, Non-Hispanic', 2, '0000-00-00 00:00:00', NULL),
(3, 'Hispanic', 3, '0000-00-00 00:00:00', NULL),
(4, 'American Indian or Native Alaskan', 4, '0000-00-00 00:00:00', NULL),
(5, 'Pacific Islander', 5, '0000-00-00 00:00:00', NULL),
(6, 'Asian', 6, '0000-00-00 00:00:00', NULL),
(7, 'Indian', 7, '0000-00-00 00:00:00', NULL),
(8, 'Middle Eastern', 8, '0000-00-00 00:00:00', NULL),
(9, 'African', 9, '0000-00-00 00:00:00', NULL),
(10, 'Mixed Race', 10, '0000-00-00 00:00:00', NULL),
(11, 'Other', 11, '0000-00-00 00:00:00', NULL);

--
-- Triggers `ethnicity`
--
DELIMITER $$
CREATE TRIGGER `ethnicity_updated_by_before_insert` BEFORE INSERT ON `ethnicity` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `ethnicity_updated_by_before_update` BEFORE UPDATE ON `ethnicity` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `filters`
--

CREATE TABLE `filters` (
  `filter_id` int(11) NOT NULL,
  `filter_name` varchar(255) DEFAULT NULL,
  `school_id` int(11) DEFAULT 0,
  `show_to` int(11) NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Table structure for table `filter_fields`
--

CREATE TABLE `filter_fields` (
  `filter_field_id` int(11) NOT NULL,
  `filter_id` int(11) DEFAULT NULL,
  `filter_column` varchar(255) DEFAULT NULL,
  `filter_value` longtext DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Table structure for table `gradebook_assignments`
--

CREATE TABLE `gradebook_assignments` (
  `assignment_id` int(8) NOT NULL,
  `staff_id` decimal(10,0) DEFAULT NULL,
  `marking_period_id` int(11) DEFAULT NULL,
  `course_period_id` decimal(10,0) DEFAULT NULL,
  `course_id` decimal(10,0) DEFAULT NULL,
  `assignment_type_id` decimal(10,0) DEFAULT NULL,
  `title` varchar(100) DEFAULT NULL,
  `assigned_date` date DEFAULT NULL,
  `due_date` date DEFAULT NULL,
  `points` decimal(10,0) DEFAULT NULL,
  `description` longtext DEFAULT NULL,
  `ungraded` int(8) NOT NULL DEFAULT 1,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `gradebook_assignments`
--

INSERT INTO `gradebook_assignments` (`assignment_id`, `staff_id`, `marking_period_id`, `course_period_id`, `course_id`, `assignment_type_id`, `title`, `assigned_date`, `due_date`, `points`, `description`, `ungraded`, `last_updated`, `updated_by`) VALUES
(1, 5, 12, 1, NULL, 1, 'Assignment 1', '2025-10-27', '2025-11-04', 100, NULL, 1, '2025-10-27 08:07:16', NULL),
(2, 5, 12, 1, NULL, 2, 'Assignment 2', '2025-10-28', '2025-12-01', 50, NULL, 1, '2025-10-27 08:08:11', NULL),
(3, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-26 10:14:57', NULL),
(4, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-26 10:42:55', NULL),
(5, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-26 10:51:21', NULL),
(6, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-26 10:54:47', NULL),
(7, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-26 11:05:49', NULL),
(8, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-27 09:14:14', NULL),
(9, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-27 09:55:04', NULL),
(10, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-27 11:05:06', NULL),
(11, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-27 11:16:08', NULL),
(12, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-27 11:23:27', NULL),
(13, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-27 11:34:10', NULL),
(14, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-27 17:14:56', NULL),
(15, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-27 17:29:30', NULL),
(16, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-27 17:39:14', NULL),
(17, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-27 17:56:19', NULL),
(18, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-27 18:02:13', NULL),
(19, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-28 06:13:40', NULL),
(20, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-28 06:29:28', NULL),
(21, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-28 06:36:33', NULL),
(22, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-28 09:16:06', NULL),
(23, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-28 10:08:26', NULL),
(24, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-28 10:49:33', NULL),
(25, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-02-28 14:01:45', NULL),
(26, 1, 1, 1, 1, NULL, 'Test Assignment - Auto Test', '2026-02-26', '2026-06-01', 100, NULL, 1, '2026-03-07 03:06:54', NULL);

--
-- Triggers `gradebook_assignments`
--
DELIMITER $$
CREATE TRIGGER `gradebook_assignments_updated_by_before_insert` BEFORE INSERT ON `gradebook_assignments` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `gradebook_assignments_updated_by_before_update` BEFORE UPDATE ON `gradebook_assignments` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `gradebook_assignment_types`
--

CREATE TABLE `gradebook_assignment_types` (
  `assignment_type_id` int(8) NOT NULL,
  `staff_id` decimal(10,0) DEFAULT NULL,
  `course_id` decimal(10,0) DEFAULT NULL,
  `title` varchar(100) DEFAULT NULL,
  `final_grade_percent` decimal(6,5) DEFAULT NULL,
  `course_period_id` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `gradebook_assignment_types`
--

INSERT INTO `gradebook_assignment_types` (`assignment_type_id`, `staff_id`, `course_id`, `title`, `final_grade_percent`, `course_period_id`, `last_updated`, `updated_by`) VALUES
(1, 5, 1, 'Homework', NULL, 1, '2025-10-27 07:20:48', NULL),
(2, 5, 1, 'Classwork', NULL, 1, '2025-10-27 08:07:49', NULL);

--
-- Triggers `gradebook_assignment_types`
--
DELIMITER $$
CREATE TRIGGER `gradebook_assignment_types_updated_by_before_insert` BEFORE INSERT ON `gradebook_assignment_types` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `gradebook_assignment_types_updated_by_before_update` BEFORE UPDATE ON `gradebook_assignment_types` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `gradebook_grades`
--

CREATE TABLE `gradebook_grades` (
  `student_id` decimal(10,0) NOT NULL,
  `period_id` decimal(10,0) DEFAULT NULL,
  `course_period_id` decimal(10,0) NOT NULL,
  `assignment_id` decimal(10,0) NOT NULL,
  `points` decimal(6,2) DEFAULT NULL,
  `comment` longtext DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `gradebook_grades`
--
DELIMITER $$
CREATE TRIGGER `gradebook_grades_updated_by_before_insert` BEFORE INSERT ON `gradebook_grades` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `gradebook_grades_updated_by_before_update` BEFORE UPDATE ON `gradebook_grades` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `grades_completed`
--

CREATE TABLE `grades_completed` (
  `staff_id` decimal(10,0) NOT NULL,
  `marking_period_id` int(11) NOT NULL,
  `period_id` decimal(10,0) NOT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `grades_completed`
--

INSERT INTO `grades_completed` (`staff_id`, `marking_period_id`, `period_id`, `last_updated`, `updated_by`) VALUES
(5, 12, 1, '2025-10-27 08:31:42', NULL),
(5, 12, 3, '2025-10-27 08:53:57', NULL),
(6, 12, 6, '2025-10-27 08:53:24', NULL);

--
-- Triggers `grades_completed`
--
DELIMITER $$
CREATE TRIGGER `grades_completed_updated_by_before_insert` BEFORE INSERT ON `grades_completed` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `grades_completed_updated_by_before_update` BEFORE UPDATE ON `grades_completed` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `hacking_log`
--

CREATE TABLE `hacking_log` (
  `host_name` varchar(20) DEFAULT NULL,
  `ip_address` varchar(20) DEFAULT NULL,
  `login_date` date DEFAULT NULL,
  `version` varchar(20) DEFAULT NULL,
  `php_self` varchar(20) DEFAULT NULL,
  `document_root` varchar(100) DEFAULT NULL,
  `script_name` varchar(100) DEFAULT NULL,
  `modname` varchar(100) DEFAULT NULL,
  `username` varchar(20) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `hacking_log`
--
DELIMITER $$
CREATE TRIGGER `hacking_log_updated_by_before_insert` BEFORE INSERT ON `hacking_log` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `hacking_log_updated_by_before_update` BEFORE UPDATE ON `hacking_log` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `history_marking_periods`
--

CREATE TABLE `history_marking_periods` (
  `parent_id` int(11) DEFAULT NULL,
  `mp_type` char(20) DEFAULT NULL,
  `name` char(30) DEFAULT NULL,
  `post_end_date` date DEFAULT NULL,
  `school_id` int(11) DEFAULT NULL,
  `syear` int(11) DEFAULT NULL,
  `marking_period_id` int(11) NOT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `history_marking_periods`
--
DELIMITER $$
CREATE TRIGGER `history_marking_periods_updated_by_before_insert` BEFORE INSERT ON `history_marking_periods` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `history_marking_periods_updated_by_before_update` BEFORE UPDATE ON `history_marking_periods` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `history_school`
--

CREATE TABLE `history_school` (
  `id` int(11) NOT NULL,
  `student_id` int(11) NOT NULL,
  `marking_period_id` int(11) NOT NULL,
  `school_name` varchar(100) NOT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `history_school`
--
DELIMITER $$
CREATE TRIGGER `history_school_updated_by_before_insert` BEFORE INSERT ON `history_school` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `history_school_updated_by_before_update` BEFORE UPDATE ON `history_school` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `honor_roll`
--

CREATE TABLE `honor_roll` (
  `id` int(11) NOT NULL,
  `school_id` int(11) NOT NULL,
  `syear` int(4) NOT NULL,
  `title` varchar(100) NOT NULL,
  `value` varchar(100) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `honor_roll`
--
DELIMITER $$
CREATE TRIGGER `honor_roll_updated_by_before_insert` BEFORE INSERT ON `honor_roll` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `honor_roll_updated_by_before_update` BEFORE UPDATE ON `honor_roll` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `language`
--

CREATE TABLE `language` (
  `language_id` int(8) NOT NULL,
  `language_name` varchar(127) NOT NULL,
  `sort_order` int(8) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `language`
--

INSERT INTO `language` (`language_id`, `language_name`, `sort_order`, `last_updated`, `updated_by`) VALUES
(1, 'English', 1, '2025-10-25 00:00:00', NULL),
(2, 'Arabic', 2, '2025-10-25 00:00:00', NULL),
(3, 'Bengali', 3, '2025-10-25 00:00:00', NULL),
(4, 'Chinese', 4, '2025-10-25 00:00:00', NULL),
(5, 'French', 5, '2025-10-25 00:00:00', NULL),
(6, 'German', 6, '2025-10-25 00:00:00', NULL),
(7, 'Haitian Creole', 7, '2025-10-25 00:00:00', NULL),
(8, 'Hindi', 8, '2025-10-25 00:00:00', NULL),
(9, 'Italian', 9, '2025-10-25 00:00:00', NULL),
(10, 'Japanese', 10, '2025-10-25 00:00:00', NULL),
(11, 'Korean', 11, '2025-10-25 00:00:00', NULL),
(12, 'Malay', 12, '2025-10-25 00:00:00', NULL),
(13, 'Polish', 13, '2025-10-25 00:00:00', NULL),
(14, 'Portuguese', 14, '2025-10-25 00:00:00', NULL),
(15, 'Russian', 15, '2025-10-25 00:00:00', NULL),
(16, 'Spanish', 16, '2025-10-25 00:00:00', NULL),
(17, 'Thai', 17, '2025-10-25 00:00:00', NULL),
(18, 'Turkish', 18, '2025-10-25 00:00:00', NULL),
(19, 'Urdu', 19, '2025-10-25 00:00:00', NULL),
(20, 'Vietnamese', 20, '2025-10-25 00:00:00', NULL);

--
-- Triggers `language`
--
DELIMITER $$
CREATE TRIGGER `language_updated_by_before_insert` BEFORE INSERT ON `language` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `language_updated_by_before_update` BEFORE UPDATE ON `language` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `login_authentication`
--

CREATE TABLE `login_authentication` (
  `id` int(11) NOT NULL,
  `user_id` int(11) NOT NULL,
  `profile_id` int(11) NOT NULL,
  `username` varchar(255) DEFAULT NULL,
  `password` varchar(255) DEFAULT NULL,
  `last_login` datetime DEFAULT NULL,
  `failed_login` int(3) NOT NULL DEFAULT 0,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `login_authentication`
--

INSERT INTO `login_authentication` (`id`, `user_id`, `profile_id`, `username`, `password`, `last_login`, `failed_login`, `last_updated`, `updated_by`) VALUES
(1, 1, 0, 'admin', '$2a$10$a5.rZDFe2UoDzIp3.lxQY.twVW1tUSn3fLn3XCjkoAJkTwqz7Gs1a', '2026-04-27 20:29:03', 0, '2026-04-27 14:59:03', '1'),
(2, 1, 3, 'Vihaan', '$2y$10.ZSVK3ZAWUUJAUTIj8mz./qDgXFicbNr6g7cKtWO.jfpOvY8.iYq', NULL, 0, '2025-10-07 13:51:27', NULL),
(3, 2, 3, 'arthur', '$2y$10.mZybxb198GWmiqibjzXvJpEhpIHi.ge', NULL, 0, '2025-10-07 13:53:12', NULL),
(4, 3, 3, 'sophia', '$2y$10', NULL, 0, '2025-10-07 13:56:34', NULL),
(5, 4, 3, 'wang', '$2y$10.Lq.2HB2JUJMj69S5TCpxqSi8/w6PbKS', NULL, 0, '2025-10-07 14:29:55', NULL),
(6, 5, 3, 'clare', '$2y$10.AB.5npw.', NULL, 0, '2025-10-07 15:21:24', NULL),
(7, 6, 3, 'amelia', '$2y$10/AgUtfbmlG8ZEzxwX3KZo6bka4Qu', NULL, 0, '2025-10-07 15:22:15', NULL),
(8, 7, 3, 'audre', '$2y$10', NULL, 0, '2025-10-07 15:23:15', NULL),
(9, 8, 3, 'kwame', '$2y$10.a91uoVOlp5e5S5xgDdGTluSe/HuzPHC', NULL, 0, '2025-10-07 15:29:04', NULL),
(10, 9, 3, 'james', '$2y$10$.xlDEO0J6PD0CUULOHjzYul3288OJYhw5cPy3W9MZPRELGa0ukeIW', NULL, 0, '2025-10-07 15:35:02', NULL),
(11, 10, 3, 'aarohi', '$2y$10$3iK.Pl1f5/paw9Xy.seMP.gt9aEbkaKjxfBxAj.UVz.bY0TrB0.i6', NULL, 0, '2025-10-07 15:39:28', NULL),
(12, 11, 3, 'luis', '$2y$10/WNZwW3pGqDixd8UeqYl5jEHzPlCbsHBV5jPKTD.QN.BHMR2', NULL, 0, '2025-10-07 15:40:43', NULL),
(13, 12, 3, 'oliver', '$2y$10', NULL, 0, '2025-10-07 15:41:40', NULL),
(14, 13, 3, 'akari', '$2y$10/tDKp4ClO7LWeG0tFXLW905uGNke0VawzkUPP8RgCGMW', NULL, 0, '2025-10-07 15:42:33', NULL),
(15, 14, 3, 'liwei', '$2y$10.QjONVy', NULL, 0, '2025-10-07 15:43:24', NULL),
(16, 15, 3, 'akio', '$2y$10.tV6KEBRaoS', NULL, 0, '2025-10-07 15:44:20', NULL),
(17, 3, 0, 'timjones', '$2y$10.Nf60E5qJFj5lW2XcNs6uqfsb9JD6cLLpgTtzCg2ihD/FALvTBFa', NULL, 0, '2025-10-05 21:31:46', NULL),
(18, 4, 0, 'timejones', '$2y$10..oET37ulhAb/HL8w1Y9JONtG3EkSknG', NULL, 0, '2025-10-05 22:58:16', NULL),
(19, 5, 2, 'kiplling', '$2y$10$fvcNE65tlLcpeQQAnKJabe8CaTJk6ca9IxmByre0DhZjV61T8hqCe', '2026-04-27 20:26:47', 0, '2026-04-27 14:56:47', '5'),
(20, 6, 2, 'charles', '$2y$10$WQDzgETjsdRg9.kkZxX6SuSI4Ap1JgoB.mKs2ao3Eh0wFvA5fuILa', '2026-04-28 10:55:05', 0, '2026-04-28 05:25:05', NULL),
(21, 7, 2, 'davidhilbert', '$2y$10.XkVwLgHIOfeiEgFm3R8SgeO72OawTsblb5DlXMz6', NULL, 0, '2025-10-24 17:57:45', NULL);

--
-- Triggers `login_authentication`
--
DELIMITER $$
CREATE TRIGGER `login_authentication_updated_by_before_insert` BEFORE INSERT ON `login_authentication` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `login_authentication_updated_by_before_update` BEFORE UPDATE ON `login_authentication` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `tu_login_authentication` AFTER UPDATE ON `login_authentication` FOR EACH ROW BEGIN
 
         UPDATE `msg_inbox` SET `from_user` = REPLACE(`from_user`, OLD.username, NEW.username) WHERE `from_user` = OLD.username;
 
 
         UPDATE `msg_inbox` SET `to_user` = REPLACE(`to_user`, OLD.username, NEW.username) WHERE `to_user` = OLD.username;
         UPDATE `msg_inbox` SET `to_user` = REPLACE(`to_user`, CONCAT(',', OLD.username, ','), CONCAT(',', NEW.username, ',')) WHERE `to_user` LIKE CONCAT ('%,', OLD.username, ',%');
         UPDATE `msg_inbox` SET `to_user` = REPLACE(`to_user`, CONCAT(OLD.username, ','), CONCAT(NEW.username, ',')) WHERE `to_user` LIKE CONCAT(OLD.username, ',%');
         UPDATE `msg_inbox` SET `to_user` = REPLACE(`to_user`, CONCAT(',', OLD.username), CONCAT(',', NEW.username)) WHERE `to_user` LIKE CONCAT('%,', OLD.username);
 
 
         UPDATE `msg_inbox` SET `istrash` = REPLACE (`istrash`, OLD.username, NEW.username) WHERE `istrash` = OLD.username;
         UPDATE `msg_inbox` SET `istrash` = REPLACE (`istrash`, CONCAT(',', OLD.username, ','), CONCAT(',', NEW.username, ',')) WHERE `istrash` LIKE CONCAT ('%,', OLD.username, ',%');
         UPDATE `msg_inbox` SET `istrash` = REPLACE (`istrash`, CONCAT(OLD.username, ','), CONCAT(NEW.username, ',')) WHERE `istrash` LIKE CONCAT(OLD.username, ',%');
         UPDATE `msg_inbox` SET `istrash` = REPLACE (`istrash`, CONCAT(',', OLD.username), CONCAT(',', NEW.username)) WHERE `istrash` LIKE CONCAT('%,', OLD.username);
 
 
         UPDATE `msg_inbox` SET `to_multiple_users` = REPLACE(`to_multiple_users`, OLD.username, NEW.username) WHERE `to_multiple_users` = OLD.username;
         UPDATE `msg_inbox` SET `to_multiple_users` = REPLACE(`to_multiple_users`, CONCAT(',', OLD.username, ','), CONCAT(',', NEW.username, ',')) WHERE `to_multiple_users` LIKE CONCAT('%,', OLD.username, ',%');
         UPDATE `msg_inbox` SET `to_multiple_users` = REPLACE(`to_multiple_users`, CONCAT(OLD.username, ','), CONCAT(NEW.username, ',')) WHERE `to_multiple_users` LIKE CONCAT(OLD.username, ',%'); 
         UPDATE `msg_inbox` SET `to_multiple_users` = REPLACE(`to_multiple_users` , CONCAT(',', OLD.username), CONCAT(',', NEW.username)) WHERE `to_multiple_users` LIKE CONCAT('%,', OLD.username);
  
 
         UPDATE `msg_inbox` SET `to_cc` = REPLACE (`to_cc`, OLD.username, NEW.username) WHERE  `to_cc` = OLD.username;
         UPDATE `msg_inbox` SET `to_cc` = REPLACE (`to_cc`, CONCAT(',', OLD.username, ','), CONCAT(',', NEW.username, ',')) WHERE `to_cc` LIKE CONCAT('%,', OLD.username, ',%');
         UPDATE `msg_inbox` SET `to_cc` = REPLACE (`to_cc`, CONCAT(OLD.username, ','), CONCAT(NEW.username, ',')) WHERE `to_cc` LIKE CONCAT (OLD.username, ',%');
         UPDATE `msg_inbox` SET `to_cc` = REPLACE (`to_cc`, CONCAT(',', OLD.username), CONCAT(',', NEW.username)) WHERE `to_cc` LIKE CONCAT('%,', OLD.username);
 
 
         UPDATE `msg_inbox` SET `to_cc_multiple` = REPLACE(`to_cc_multiple`, OLD.username, NEW.username) WHERE `to_cc_multiple` = OLD.username;
         UPDATE `msg_inbox` SET `to_cc_multiple` = REPLACE(`to_cc_multiple`, CONCAT(',', OLD.username, ','), CONCAT(',', NEW.username, ',')) WHERE `to_cc_multiple` LIKE CONCAT ('%,', OLD.username, ',%');
         UPDATE `msg_inbox` SET `to_cc_multiple` = REPLACE(`to_cc_multiple`, CONCAT(OLD.username, ','), CONCAT(NEW.username, ',')) WHERE `to_cc_multiple` LIKE CONCAT(OLD.username, ',%'); 
         UPDATE `msg_inbox` SET `to_cc_multiple` = REPLACE(`to_cc_multiple`, CONCAT(',', OLD.username), CONCAT(',', NEW.username)) WHERE `to_cc_multiple` LIKE CONCAT('%,', OLD.username);  
 
 
         UPDATE `msg_inbox` SET `to_bcc` = REPLACE(`to_bcc`, OLD.username, NEW.username) WHERE  `to_bcc` = OLD.username;
         UPDATE `msg_inbox` SET `to_bcc` = REPLACE(`to_bcc`, CONCAT(',', OLD.username, ','), CONCAT(',', NEW.username, ',')) WHERE `to_bcc` LIKE CONCAT('%,', OLD.username,',%');
         UPDATE `msg_inbox` SET `to_bcc` = REPLACE(`to_bcc`, CONCAT(OLD.username, ','), CONCAT(NEW.username, ',')) WHERE `to_bcc` LIKE CONCAT(OLD.username, ',%');  
         UPDATE `msg_inbox` SET `to_bcc` = REPLACE(`to_bcc`, CONCAT(',', OLD.username), CONCAT(',', NEW.username)) WHERE `to_bcc` LIKE CONCAT ('%,', OLD.username);
 
 
         UPDATE `msg_inbox` SET `to_bcc_multiple` = REPLACE(`to_bcc_multiple`, OLD.username, NEW.username) WHERE `to_bcc_multiple` = OLD.username;
         UPDATE `msg_inbox` SET `to_bcc_multiple` = REPLACE(`to_bcc_multiple`, CONCAT(',', OLD.username, ','), CONCAT(',', NEW.username, ',')) WHERE `to_bcc_multiple` LIKE CONCAT('%,', OLD.username, ',%');
         UPDATE `msg_inbox` SET `to_bcc_multiple` = REPLACE(`to_bcc_multiple`, CONCAT(OLD.username, ','), CONCAT(NEW.username, ',')) WHERE `to_bcc_multiple` LIKE CONCAT(OLD.username, ',%'); 
         UPDATE `msg_inbox` SET `to_bcc_multiple` = REPLACE(`to_bcc_multiple`, CONCAT(',', OLD.username), CONCAT(',', NEW.username)) WHERE `to_bcc_multiple` LIKE CONCAT('%,', OLD.username);
  
 
         UPDATE `msg_inbox` SET `mail_read_unread`= REPLACE(`mail_read_unread`, OLD.username, NEW.username) WHERE `mail_read_unread` = OLD.username;
         UPDATE `msg_inbox` SET `mail_read_unread`= REPLACE(`mail_read_unread`, CONCAT(',', OLD.username, ','), CONCAT(',', NEW.username, ',')) WHERE `mail_read_unread` LIKE CONCAT('%,', OLD.username, ',%');
         UPDATE `msg_inbox` SET `mail_read_unread`= REPLACE(`mail_read_unread`, CONCAT(OLD.username, ','), CONCAT(NEW.username, ',')) WHERE `mail_read_unread` LIKE CONCAT(OLD.username, ',%');  
         UPDATE `msg_inbox` SET `mail_read_unread`= REPLACE(`mail_read_unread`, CONCAT(',', OLD.username), CONCAT(',', NEW.username)) WHERE `mail_read_unread` LIKE CONCAT('%,', OLD.username);
 
 
         UPDATE `msg_outbox` SET `from_user` = REPLACE (`from_user`, OLD.username, NEW.username) WHERE `from_user` = OLD.username;
 
 
         UPDATE `msg_outbox` SET `to_user` = REPLACE(`to_user`, OLD.username, NEW.username) WHERE `to_user` = OLD.username;
         UPDATE `msg_outbox` SET `to_user` = REPLACE(`to_user`, CONCAT(',', OLD.username, ','), CONCAT(',', NEW.username, ',')) WHERE `to_user` LIKE CONCAT('%,', OLD.username, ',%');
         UPDATE `msg_outbox` SET `to_user` = REPLACE(`to_user`, CONCAT(OLD.username, ','), CONCAT(NEW.username, ',')) WHERE `to_user` LIKE CONCAT(OLD.username, ',%');  
         UPDATE `msg_outbox` SET `to_user` = REPLACE(`to_user`, CONCAT(',', OLD.username), CONCAT(',', NEW.username)) WHERE `to_user` LIKE CONCAT('%,', OLD.username);
 
 
         UPDATE `msg_outbox` SET `to_cc` = REPLACE(`to_cc`, OLD.username, NEW.username) WHERE  `to_cc` = OLD.username;
         UPDATE `msg_outbox` SET `to_cc` = REPLACE(`to_cc`, CONCAT(',', OLD.username, ','), CONCAT(',', NEW.username, ',')) WHERE `to_cc` LIKE CONCAT('%,', OLD.username, ',%');
         UPDATE `msg_outbox` SET `to_cc` = REPLACE(`to_cc`, CONCAT(OLD.username, ','), CONCAT(NEW.username, ',')) WHERE `to_cc` LIKE CONCAT(OLD.username, ',%');
         UPDATE `msg_outbox` SET `to_cc` = REPLACE(`to_cc`, CONCAT(',', OLD.username), CONCAT(',', NEW.username)) WHERE `to_cc` LIKE CONCAT('%,', OLD.username);
  
 
         UPDATE `msg_outbox` SET `to_bcc` = REPLACE(`to_bcc`, OLD.username, NEW.username) WHERE `to_bcc` = OLD.username;
         UPDATE `msg_outbox` SET `to_bcc` = REPLACE(`to_bcc`, CONCAT(',', OLD.username, ','), CONCAT(',', NEW.username, ',')) WHERE `to_bcc` LIKE CONCAT('%,', OLD.username, ',%');
         UPDATE `msg_outbox` SET `to_bcc` = REPLACE(`to_bcc`, CONCAT(OLD.username, ','), CONCAT(NEW.username, ',')) WHERE `to_bcc` LIKE CONCAT(OLD.username, ',%');  
         UPDATE `msg_outbox` SET `to_bcc` = REPLACE(`to_bcc`, CONCAT(',', OLD.username), CONCAT(',', NEW.username)) WHERE `to_bcc` LIKE CONCAT('%,', OLD.username);
  
 
         UPDATE `hacking_log` SET `username` = REPLACE(`username`, OLD.username, NEW.username) WHERE `username` = OLD.username;
 
 
         UPDATE `login_records` SET `user_name` = REPLACE(`user_name`, OLD.username, NEW.username) WHERE `user_name` = OLD.username;
 
 
         UPDATE `mail_group` SET `user_name` = REPLACE(`user_name`, OLD.username, NEW.username) WHERE `user_name` = OLD.username;
 
 
         UPDATE `mail_groupmembers` SET `user_name` = REPLACE(`user_name`, OLD.username, NEW.username) WHERE `user_name` =OLD.username;
 
 END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `login_message`
--

CREATE TABLE `login_message` (
  `id` int(8) NOT NULL,
  `message` longtext DEFAULT NULL,
  `display` char(1) CHARACTER SET utf8 COLLATE utf8_bin DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `login_message`
--

INSERT INTO `login_message` (`id`, `message`, `display`) VALUES
(1, 'This is a restricted network. Use of this network, its equipment, and resources is monitored at all times and requires explicit permission from the network administrator. If you do not have this permission in writing, you are violating the regulations of this network and can and will be prosecuted to the fullest extent of law. By continuing into this system, you are acknowledging that you are aware of and agree to these terms.', 'Y');

-- --------------------------------------------------------

--
-- Table structure for table `login_records`
--

CREATE TABLE `login_records` (
  `syear` decimal(5,0) DEFAULT NULL,
  `first_name` varchar(100) DEFAULT NULL,
  `last_name` varchar(100) DEFAULT NULL,
  `profile` varchar(50) DEFAULT NULL,
  `user_name` varchar(100) DEFAULT NULL,
  `login_time` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `faillog_count` decimal(4,0) DEFAULT NULL,
  `staff_id` decimal(10,0) DEFAULT NULL,
  `id` int(8) NOT NULL,
  `faillog_time` varchar(255) DEFAULT NULL,
  `ip_address` varchar(20) DEFAULT NULL,
  `status` varchar(50) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `login_records`
--

INSERT INTO `login_records` (`syear`, `first_name`, `last_name`, `profile`, `user_name`, `login_time`, `faillog_count`, `staff_id`, `id`, `faillog_time`, `ip_address`, `status`, `school_id`, `updated_by`) VALUES
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-01-23 00:33:06', 0, 1, 1, NULL, '::1', 'Success', 1, '1'),
(NULL, NULL, NULL, NULL, 'teacher', '2026-01-23 05:17:31', NULL, NULL, 2, '2026-01-23 06:17:31', '::1', 'Failed', NULL, NULL),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-01-23 00:48:48', 0, 1, 3, NULL, '::1', 'Success', 1, '1'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-01-23 00:50:34', 0, 6, 4, NULL, '::1', 'Success', 1, '6'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-01-23 00:51:23', 0, 1, 5, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-01-23 00:51:50', 0, 1, 6, NULL, '::1', 'Success', 1, '1'),
(2025, 'Rudyard', 'Kipling', 'teacher', 'kiplling', '2026-01-23 00:52:36', 0, 5, 7, NULL, '::1', 'Success', 1, '5'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-01-23 00:56:01', 0, 1, 8, NULL, '::1', 'Success', 1, '1'),
(2025, 'Rudyard', 'Kipling', 'teacher', 'kiplling', '2026-01-23 00:57:43', 0, 5, 9, NULL, '::1', 'Success', 1, '5'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-01-23 00:58:17', 0, 1, 10, NULL, '::1', 'Success', 1, '1'),
(2025, 'Rudyard', 'Kipling', 'teacher', 'kiplling', '2026-01-23 01:01:42', 0, 5, 11, NULL, '::1', 'Success', 1, '5'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-01-23 01:02:10', 0, 1, 12, NULL, '::1', 'Success', 1, '1'),
(2025, 'Rudyard', 'Kipling', 'teacher', 'kiplling', '2026-01-23 01:05:10', 0, 5, 13, NULL, '::1', 'Success', 1, '5'),
(2025, 'Rudyard', 'Kipling', 'teacher', 'kiplling', '2026-01-23 01:06:34', 0, 5, 14, NULL, '::1', 'Success', 1, '5'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-01-28 11:21:58', 0, 1, 15, NULL, '::1', 'Success', 1, '1'),
(2025, 'Rudyard', 'Kipling', 'teacher', 'kiplling', '2026-01-28 11:24:33', 0, 5, 16, NULL, '::1', 'Success', 1, '5'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-15 07:33:04', 0, 1, 17, NULL, '::1', 'Success', 1, '1'),
(0, '', '', '', 'admin', '2026-02-17 07:18:02', 0, 0, 18, NULL, '::1', 'Failed', 0, '0'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-17 07:20:20', 1, 1, 19, NULL, '::1', 'Success', 1, '1'),
(0, '', '', '', 'admin', '2026-02-17 08:20:18', 0, 0, 20, NULL, '::1', 'Failed', 0, '0'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-17 12:05:10', 1, 1, 21, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-17 12:34:37', 0, 1, 22, NULL, '::1', 'Success', 1, '1'),
(2025, 'Rudyard', 'Kipling', 'teacher', 'kiplling', '2026-02-18 03:54:43', 0, 5, 23, NULL, '::1', 'Success', 1, '5'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-18 03:58:30', 0, 1, 24, NULL, '::1', 'Success', 1, '1'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 04:00:25', 0, 6, 25, NULL, '::1', 'Success', 1, '6'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-18 04:00:48', 0, 1, 26, NULL, '::1', 'Success', 1, '1'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 04:02:56', 0, 6, 27, NULL, '::1', 'Success', 1, '6'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-18 04:03:41', 0, 1, 28, NULL, '::1', 'Success', 1, '1'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 04:05:01', 0, 6, 29, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 04:52:25', 0, 6, 30, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 04:53:04', 0, 6, 31, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 04:53:18', 0, 6, 32, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 04:55:02', 0, 6, 33, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 04:55:24', 0, 6, 34, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 04:56:11', 0, 6, 35, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 05:01:18', 0, 6, 36, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 05:02:17', 0, 6, 37, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 05:02:31', 0, 6, 38, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 05:02:55', 0, 6, 39, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 05:04:16', 0, 6, 40, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 05:05:42', 0, 6, 41, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 05:15:29', 0, 6, 42, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 05:16:08', 0, 6, 43, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 05:16:30', 0, 6, 44, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 05:47:19', 0, 6, 45, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 05:50:40', 0, 6, 46, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 05:56:55', 0, 6, 47, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 05:59:57', 0, 6, 48, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 06:01:40', 0, 6, 49, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 06:03:46', 0, 6, 50, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 10:13:42', 0, 6, 51, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-18 10:14:17', 0, 6, 52, NULL, '::1', 'Success', 1, '6'),
(0, '', '', '', 'admin', '2026-02-18 11:27:57', 0, 0, 53, NULL, '::1', 'Failed', 0, '0'),
(0, '', '', '', 'admin', '2026-02-18 11:28:48', 0, 0, 54, NULL, '::1', 'Failed', 0, '0'),
(0, '', '', '', 'admin', '2026-02-18 11:28:58', 0, 0, 55, NULL, '::1', 'Failed', 0, '0'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-19 00:50:40', 0, 6, 56, NULL, '::1', 'Success', 1, '6'),
(0, '', '', '', 'kiplling', '2026-02-26 04:28:04', 0, 0, 57, NULL, '::1', 'Failed', 0, '0'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-26 04:44:41', 0, 1, 58, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-26 05:12:07', 0, 1, 59, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-26 05:12:39', 0, 1, 60, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-26 05:21:06', 0, 1, 61, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-26 05:24:32', 0, 1, 62, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-26 05:28:56', 0, 1, 63, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-26 05:35:34', 0, 1, 64, NULL, '::1', 'Success', 1, '1'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-27 01:04:16', 0, 6, 65, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-02-27 02:55:12', 0, 6, 66, NULL, '::1', 'Success', 1, '6'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 02:54:41', 0, 1, 67, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 02:56:32', 0, 1, 68, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 02:56:45', 0, 1, 69, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 02:57:19', 0, 1, 70, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 03:01:55', 0, 1, 71, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 03:02:30', 0, 1, 72, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 03:04:53', 0, 1, 73, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 03:09:05', 0, 1, 74, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 03:09:31', 0, 1, 75, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 03:10:19', 0, 1, 76, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 03:13:12', 0, 1, 77, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 03:16:05', 0, 1, 78, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 03:22:15', 0, 1, 79, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 03:28:14', 0, 1, 80, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 03:34:31', 0, 1, 81, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 03:42:53', 0, 1, 82, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 03:43:57', 0, 1, 83, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 04:24:48', 0, 1, 84, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 05:25:41', 0, 1, 85, NULL, '::1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 05:28:34', 0, 1, 86, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 05:33:33', 0, 1, 87, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 05:34:50', 0, 1, 88, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 05:45:52', 0, 1, 89, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 05:53:13', 0, 1, 90, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 06:03:55', 0, 1, 91, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 11:44:13', 0, 1, 92, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 11:44:40', 0, 1, 93, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 11:59:14', 0, 1, 94, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 12:08:59', 0, 1, 95, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(0, '', '', '', 'admin', '2026-02-27 12:17:16', 0, 0, 96, NULL, '::ffff:127.0.0.1', 'Failed', 0, '0'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 12:26:03', 0, 1, 97, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 12:31:56', 0, 1, 98, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-27 12:39:57', 0, 1, 99, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-28 00:43:25', 0, 1, 100, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-28 00:59:13', 0, 1, 101, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-28 01:06:19', 0, 1, 102, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-28 03:45:12', 0, 1, 103, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-28 03:45:51', 0, 1, 104, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-28 04:29:36', 0, 1, 105, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-28 04:38:13', 0, 1, 106, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-28 05:18:59', 0, 1, 107, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-28 05:19:20', 0, 1, 108, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-28 08:30:40', 0, 1, 109, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-02-28 08:31:29', 0, 1, 110, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-03-03 00:46:11', 0, 6, 111, NULL, '::ffff:127.0.0.1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-03-03 01:17:41', 0, 6, 112, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-03-03 01:19:59', 0, 6, 113, NULL, '::1', 'Success', 1, '6'),
(NULL, NULL, NULL, NULL, 'admin', '2026-03-07 03:02:33', NULL, NULL, 114, '2026-03-07 04:02:33', '::1', 'Failed', NULL, NULL),
(NULL, NULL, NULL, NULL, 'admin', '2026-03-07 03:02:38', NULL, NULL, 115, '2026-03-07 04:02:38', '::1', 'Failed', NULL, NULL),
(NULL, NULL, NULL, NULL, 'admin', '2026-03-07 03:02:53', NULL, NULL, 116, '2026-03-07 04:02:53', '::1', 'Failed', NULL, NULL),
(NULL, NULL, NULL, NULL, 'admin', '2026-03-07 03:03:11', NULL, NULL, 117, '2026-03-07 04:03:11', '::1', 'Failed', NULL, NULL),
(NULL, NULL, NULL, NULL, 'admin', '2026-03-07 03:03:17', NULL, NULL, 118, '2026-03-07 04:03:17', '::1', 'Failed', NULL, NULL),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-03-06 21:33:27', 0, 6, 119, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-03-06 21:33:39', 0, 6, 120, NULL, '::1', 'Success', 1, '6'),
(NULL, NULL, NULL, NULL, 'admin', '2026-03-07 03:03:47', NULL, NULL, 121, '2026-03-07 04:03:47', '::1', 'Failed', NULL, NULL),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-03-06 22:33:51', 0, 6, 122, NULL, '::1', 'Success', 1, '6'),
(NULL, NULL, NULL, NULL, 'admin', '2026-03-07 03:04:00', NULL, NULL, 123, '2026-03-07 04:04:00', '::1', 'Failed', NULL, NULL),
(NULL, NULL, NULL, NULL, 'admin', '2026-03-07 03:04:06', NULL, NULL, 124, '2026-03-07 04:04:06', '::1', 'Failed', NULL, NULL),
(NULL, NULL, NULL, NULL, 'Admin', '2026-03-07 03:04:11', NULL, NULL, 125, '2026-03-07 04:04:11', '::1', 'Failed', NULL, NULL),
(NULL, NULL, NULL, NULL, 'Admin', '2026-03-07 03:04:48', NULL, NULL, 126, '2026-03-07 04:04:48', '::1', 'Failed', NULL, NULL),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-03-06 21:36:38', 0, 1, 127, NULL, '::ffff:127.0.0.1', 'Success', 1, '1'),
(NULL, NULL, NULL, NULL, 'Admin', '2026-03-07 03:06:57', NULL, NULL, 128, '2026-03-07 04:06:57', '::1', 'Failed', NULL, NULL),
(NULL, NULL, NULL, NULL, 'Admin', '2026-03-07 03:07:03', NULL, NULL, 129, '2026-03-07 04:07:03', '::1', 'Failed', NULL, NULL),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'Admin', '2026-03-06 23:02:01', 0, 1, 130, NULL, '::1', 'Success', 1, '1'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-03-06 23:26:26', 0, 6, 131, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-04-27 09:24:38', 0, 6, 132, NULL, '::1', 'Success', 1, '6'),
(2025, 'Rudyard', 'Kipling', 'teacher', 'kiplling', '2026-04-27 11:26:47', 1, 5, 133, NULL, '::1', 'Success', 1, '5'),
(2025, 'Himavarshith Reddy', 'Gundam', 'admin', 'admin', '2026-04-27 11:29:03', 0, 1, 134, NULL, '::1', 'Success', 1, '1'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-04-27 09:30:48', 0, 6, 135, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-04-27 09:36:34', 0, 6, 136, NULL, '::1', 'Success', 1, '6'),
(2025, 'Charles', 'Dickens', 'teacher', 'charles', '2026-04-27 23:55:05', 0, 6, 137, NULL, '::1', 'Success', 1, '6');

--
-- Triggers `login_records`
--
DELIMITER $$
CREATE TRIGGER `login_records_updated_by_before_insert` BEFORE INSERT ON `login_records` FOR EACH ROW BEGIN SET new.updated_by=new.staff_id; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `login_records_updated_by_before_update` BEFORE UPDATE ON `login_records` FOR EACH ROW BEGIN SET new.updated_by=new.staff_id; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `log_maintain`
--

CREATE TABLE `log_maintain` (
  `id` int(8) NOT NULL,
  `value` decimal(30,0) DEFAULT NULL,
  `session_id` varchar(100) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `log_maintain`
--

INSERT INTO `log_maintain` (`id`, `value`, `session_id`, `last_updated`, `updated_by`) VALUES
(15, 579226148, 'ararbvhnr6ot2311dqtaij81j8', '2026-01-28 15:54:33', '5'),
(16, 1221501416, '6kc43jg2aaitoorqs7v0vad7nt', '2026-02-15 12:03:04', '1'),
(23, 216794662, '0a348nm3309jlvqe4h7i84bmoq', '2026-02-18 08:35:01', '6'),
(26, 1174133457, '2r3hfhj64hoddu4bjbugbi5k5e', '2026-03-07 03:32:01', '1'),
(28, 239017629, 'to0ept67u3bgikmuf32a4l5tkk', '2026-04-27 14:59:03', '1');

--
-- Triggers `log_maintain`
--
DELIMITER $$
CREATE TRIGGER `log_maintain_updated_by_before_insert` BEFORE INSERT ON `log_maintain` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `log_maintain_updated_by_before_update` BEFORE UPDATE ON `log_maintain` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `lunch_period`
--

CREATE TABLE `lunch_period` (
  `student_id` decimal(10,0) DEFAULT NULL,
  `school_date` date DEFAULT NULL,
  `period_id` decimal(10,0) DEFAULT NULL,
  `attendance_code` decimal(10,0) DEFAULT NULL,
  `attendance_teacher_code` decimal(10,0) DEFAULT NULL,
  `attendance_reason` varchar(100) DEFAULT NULL,
  `admin` varchar(1) DEFAULT NULL,
  `course_period_id` decimal(10,0) DEFAULT NULL,
  `marking_period_id` int(11) DEFAULT NULL,
  `lunch_period` varchar(100) DEFAULT NULL,
  `table_name` decimal(10,0) DEFAULT NULL,
  `comment` varchar(100) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `lunch_period`
--
DELIMITER $$
CREATE TRIGGER `lunch_period_updated_by_before_insert` BEFORE INSERT ON `lunch_period` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `lunch_period_updated_by_before_update` BEFORE UPDATE ON `lunch_period` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `mail_group`
--

CREATE TABLE `mail_group` (
  `group_id` int(11) NOT NULL,
  `group_name` varchar(255) NOT NULL,
  `description` varchar(255) NOT NULL,
  `user_name` varchar(255) NOT NULL,
  `creation_date` datetime NOT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `school_id` int(11) NOT NULL,
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `mail_group`
--
DELIMITER $$
CREATE TRIGGER `mail_group_updated_by_before_insert` BEFORE INSERT ON `mail_group` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `mail_group_updated_by_before_update` BEFORE UPDATE ON `mail_group` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `mail_groupmembers`
--

CREATE TABLE `mail_groupmembers` (
  `id` int(11) NOT NULL,
  `group_id` int(11) NOT NULL,
  `user_name` varchar(255) NOT NULL,
  `profile` varchar(255) NOT NULL,
  `school_id` int(11) NOT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `mail_groupmembers`
--
DELIMITER $$
CREATE TRIGGER `mail_groupmembers_updated_by_before_insert` BEFORE INSERT ON `mail_groupmembers` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `mail_groupmembers_updated_by_before_update` BEFORE UPDATE ON `mail_groupmembers` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Stand-in structure for view `marking_periods`
-- (See below for the actual view)
--
CREATE TABLE `marking_periods` (
`marking_period_id` int(11)
,`mp_source` varchar(7)
,`syear` decimal(10,0)
,`school_id` decimal(10,0)
,`mp_type` varchar(20)
,`title` varchar(50)
,`short_name` varchar(10)
,`sort_order` decimal(10,0)
,`parent_id` decimal(10,0)
,`grandparent_id` decimal(10,0)
,`start_date` date
,`end_date` date
,`post_start_date` date
,`post_end_date` date
,`does_grades` varchar(1)
,`does_exam` varchar(1)
,`does_comments` varchar(1)
);

-- --------------------------------------------------------

--
-- Table structure for table `marking_period_id_generator`
--

CREATE TABLE `marking_period_id_generator` (
  `id` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `marking_period_id_generator`
--

INSERT INTO `marking_period_id_generator` (`id`) VALUES
(1),
(12),
(13),
(14),
(15),
(16),
(17),
(18),
(19),
(20),
(21),
(22),
(23),
(24);

-- --------------------------------------------------------

--
-- Table structure for table `medical_info`
--

CREATE TABLE `medical_info` (
  `id` int(11) NOT NULL,
  `student_id` int(11) NOT NULL,
  `syear` int(11) NOT NULL,
  `school_id` int(11) NOT NULL,
  `physician` varchar(255) DEFAULT NULL,
  `physician_phone` varchar(255) DEFAULT NULL,
  `preferred_hospital` varchar(255) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `medical_info`
--

INSERT INTO `medical_info` (`id`, `student_id`, `syear`, `school_id`, `physician`, `physician_phone`, `preferred_hospital`, `last_updated`, `updated_by`) VALUES
(1, 1, 2025, 1, NULL, NULL, NULL, '2025-12-22 00:41:21', NULL),
(2, 2, 2025, 1, NULL, NULL, NULL, '2025-12-22 00:41:21', NULL),
(3, 3, 2025, 1, NULL, NULL, NULL, '2025-12-22 00:41:21', NULL),
(4, 4, 2025, 1, NULL, NULL, NULL, '2025-12-22 00:41:21', NULL),
(5, 5, 2025, 1, NULL, NULL, NULL, '2025-12-22 00:41:21', NULL),
(6, 6, 2025, 1, NULL, NULL, NULL, '2025-12-22 00:41:21', NULL),
(7, 7, 2025, 1, NULL, NULL, NULL, '2025-12-22 00:41:21', NULL),
(8, 8, 2025, 1, NULL, NULL, NULL, '2025-12-22 00:41:21', NULL),
(9, 9, 2025, 1, NULL, NULL, NULL, '2025-12-22 00:41:21', NULL),
(10, 10, 2025, 1, NULL, NULL, NULL, '2025-12-22 00:41:21', NULL),
(11, 11, 2025, 1, NULL, NULL, NULL, '2025-12-22 00:41:21', NULL),
(12, 12, 2025, 1, NULL, NULL, NULL, '2025-12-22 00:41:21', NULL),
(13, 13, 2025, 1, NULL, NULL, NULL, '2025-12-22 00:41:21', NULL),
(14, 14, 2025, 1, NULL, NULL, NULL, '2025-12-22 00:41:21', NULL),
(15, 15, 2025, 1, NULL, NULL, NULL, '2025-12-22 00:41:21', NULL);

--
-- Triggers `medical_info`
--
DELIMITER $$
CREATE TRIGGER `medical_info_updated_by_before_insert` BEFORE INSERT ON `medical_info` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `medical_info_updated_by_before_update` BEFORE UPDATE ON `medical_info` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `missing_attendance`
--

CREATE TABLE `missing_attendance` (
  `school_id` int(11) NOT NULL,
  `syear` varchar(6) NOT NULL,
  `school_date` date NOT NULL,
  `course_period_id` int(11) NOT NULL,
  `period_id` int(11) NOT NULL,
  `teacher_id` int(11) NOT NULL,
  `secondary_teacher_id` int(11) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `missing_attendance`
--

INSERT INTO `missing_attendance` (`school_id`, `syear`, `school_date`, `course_period_id`, `period_id`, `teacher_id`, `secondary_teacher_id`, `last_updated`, `updated_by`) VALUES
(1, '2025', '2025-08-06', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-08-13', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-08-25', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-08-27', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-09-03', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-09-08', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-09-10', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-09-15', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-09-17', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-09-22', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-09-24', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-09-29', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-10-01', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-10-06', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-10-08', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-10-15', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-10-20', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-10-29', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-11-03', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-11-05', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-11-10', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-11-12', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-11-17', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-11-19', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-11-24', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-11-26', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-12-01', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-12-03', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-12-08', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-12-10', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-12-15', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-12-17', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2026-01-05', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2026-01-07', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2026-01-12', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2026-01-14', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2026-01-19', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2026-01-21', 1, 1, 5, NULL, '2026-01-23 05:27:19', '1'),
(1, '2025', '2025-08-08', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-08-15', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-08-22', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-08-29', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-09-05', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-09-12', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-09-19', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-09-26', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-10-03', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-10-10', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-10-17', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-10-24', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-10-31', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-11-07', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-11-14', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-11-21', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-11-28', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-12-05', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-12-12', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2025-12-19', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2026-01-09', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2026-01-16', 4, 8, 6, NULL, '2026-01-23 05:34:15', '1'),
(1, '2025', '2026-02-19', 5, 6, 6, NULL, '2026-03-07 03:35:34', '1'),
(1, '2025', '2026-02-20', 5, 6, 6, NULL, '2026-03-07 03:35:34', '1'),
(1, '2025', '2026-02-23', 5, 6, 6, NULL, '2026-03-07 03:35:34', '1'),
(1, '2025', '2026-02-24', 5, 6, 6, NULL, '2026-03-07 03:35:34', '1'),
(1, '2025', '2026-02-25', 5, 6, 6, NULL, '2026-03-07 03:35:34', '1'),
(1, '2025', '2026-02-26', 5, 6, 6, NULL, '2026-03-07 03:35:34', '1'),
(1, '2025', '2026-03-02', 5, 6, 6, NULL, '2026-03-07 03:35:34', '1'),
(1, '2025', '2026-03-03', 5, 6, 6, NULL, '2026-03-07 03:35:34', '1'),
(1, '2025', '2026-03-04', 5, 6, 6, NULL, '2026-03-07 03:35:34', '1'),
(1, '2025', '2026-03-05', 5, 6, 6, NULL, '2026-03-07 03:35:34', '1'),
(1, '2025', '2026-03-06', 5, 6, 6, NULL, '2026-03-07 03:35:34', '1');

--
-- Triggers `missing_attendance`
--
DELIMITER $$
CREATE TRIGGER `missing_attendance_updated_by_before_insert` BEFORE INSERT ON `missing_attendance` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `missing_attendance_updated_by_before_update` BEFORE UPDATE ON `missing_attendance` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `msg_inbox`
--

CREATE TABLE `msg_inbox` (
  `mail_id` int(11) NOT NULL,
  `to_user` varchar(211) NOT NULL,
  `from_user` varchar(211) NOT NULL,
  `mail_Subject` varchar(211) DEFAULT NULL,
  `mail_body` longtext NOT NULL,
  `mail_datetime` datetime DEFAULT NULL,
  `mail_attachment` varchar(211) DEFAULT NULL,
  `isdraft` int(11) DEFAULT NULL,
  `istrash` varchar(255) DEFAULT NULL,
  `to_multiple_users` varchar(255) DEFAULT NULL,
  `to_cc` varchar(255) DEFAULT NULL,
  `to_cc_multiple` varchar(255) DEFAULT NULL,
  `to_bcc` varchar(255) DEFAULT NULL,
  `to_bcc_multiple` varchar(255) DEFAULT NULL,
  `mail_read_unread` varchar(255) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `msg_inbox`
--
DELIMITER $$
CREATE TRIGGER `msg_inbox_updated_by_before_insert` BEFORE INSERT ON `msg_inbox` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `msg_inbox_updated_by_before_update` BEFORE UPDATE ON `msg_inbox` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `msg_outbox`
--

CREATE TABLE `msg_outbox` (
  `mail_id` int(11) NOT NULL,
  `from_user` varchar(211) NOT NULL,
  `to_user` varchar(211) NOT NULL,
  `mail_subject` varchar(211) DEFAULT NULL,
  `mail_body` longtext NOT NULL,
  `mail_datetime` datetime DEFAULT NULL,
  `mail_attachment` varchar(211) DEFAULT NULL,
  `istrash` int(11) DEFAULT NULL,
  `to_cc` varchar(255) DEFAULT NULL,
  `to_bcc` varchar(255) DEFAULT NULL,
  `to_grpName` varchar(255) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `msg_outbox`
--
DELIMITER $$
CREATE TRIGGER `msg_outbox_updated_by_before_insert` BEFORE INSERT ON `msg_outbox` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `msg_outbox_updated_by_before_update` BEFORE UPDATE ON `msg_outbox` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `people`
--

CREATE TABLE `people` (
  `staff_id` int(11) NOT NULL,
  `current_school_id` decimal(10,0) DEFAULT NULL,
  `title` varchar(5) DEFAULT NULL,
  `first_name` varchar(100) DEFAULT NULL,
  `last_name` varchar(100) DEFAULT NULL,
  `middle_name` varchar(100) DEFAULT NULL,
  `home_phone` varchar(255) DEFAULT NULL,
  `work_phone` varchar(255) DEFAULT NULL,
  `cell_phone` varchar(255) DEFAULT NULL,
  `email` varchar(100) DEFAULT NULL,
  `custody` varchar(1) DEFAULT NULL,
  `profile` varchar(30) DEFAULT NULL,
  `profile_id` decimal(10,0) DEFAULT NULL,
  `is_disable` varchar(10) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `people`
--
DELIMITER $$
CREATE TRIGGER `people_updated_by_before_insert` BEFORE INSERT ON `people` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `people_updated_by_before_update` BEFORE UPDATE ON `people` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `people_fields`
--

CREATE TABLE `people_fields` (
  `id` int(8) NOT NULL,
  `type` varchar(10) DEFAULT NULL,
  `search` varchar(1) DEFAULT NULL,
  `title` varchar(30) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `select_options` varchar(10000) DEFAULT NULL,
  `category_id` decimal(10,0) DEFAULT NULL,
  `system_field` char(1) DEFAULT NULL,
  `required` varchar(1) DEFAULT NULL,
  `default_selection` varchar(255) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `people_fields`
--
DELIMITER $$
CREATE TRIGGER `people_fields_updated_by_before_insert` BEFORE INSERT ON `people_fields` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `people_fields_updated_by_before_update` BEFORE UPDATE ON `people_fields` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `people_field_categories`
--

CREATE TABLE `people_field_categories` (
  `id` int(8) NOT NULL,
  `title` varchar(100) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `include` varchar(100) DEFAULT NULL,
  `admin` char(1) DEFAULT NULL,
  `teacher` char(1) DEFAULT NULL,
  `parent` char(1) DEFAULT NULL,
  `none` char(1) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `people_field_categories`
--

INSERT INTO `people_field_categories` (`id`, `title`, `sort_order`, `include`, `admin`, `teacher`, `parent`, `none`, `last_updated`, `updated_by`) VALUES
(1, 'General Info', 1, NULL, 'Y', 'Y', 'Y', 'Y', '2025-10-27 00:00:00', NULL),
(2, 'Address Info', 2, NULL, 'Y', 'Y', 'Y', 'Y', '2025-10-27 00:00:00', NULL);

--
-- Triggers `people_field_categories`
--
DELIMITER $$
CREATE TRIGGER `people_field_categories_updated_by_before_insert` BEFORE INSERT ON `people_field_categories` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `people_field_categories_updated_by_before_update` BEFORE UPDATE ON `people_field_categories` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `portal_notes`
--

CREATE TABLE `portal_notes` (
  `id` int(8) NOT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `title` varchar(255) DEFAULT NULL,
  `content` longtext DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `published_user` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `start_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL,
  `published_profiles` varchar(255) DEFAULT NULL,
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `portal_notes`
--

INSERT INTO `portal_notes` (`id`, `school_id`, `syear`, `title`, `content`, `sort_order`, `published_user`, `last_updated`, `start_date`, `end_date`, `published_profiles`, `updated_by`) VALUES
(1, NULL, 2025, 'Welcome', 'Welcome to the Greenwood International School', 1, 1, '2025-10-27 00:00:00', '2025-08-04', '2026-05-29', ',all,admin,teacher,parent,0,1,2,3,4,5,6,', NULL),
(2, 1, 2025, 'Chirstmas Week', 'Merry Christmas to all of you. Enjoy !!!', NULL, 1, '2025-10-27 00:00:00', '2025-12-25', '2025-12-31', ',0,1,2,3,4,', NULL);

--
-- Triggers `portal_notes`
--
DELIMITER $$
CREATE TRIGGER `portal_notes_updated_by_before_insert` BEFORE INSERT ON `portal_notes` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `portal_notes_updated_by_before_update` BEFORE UPDATE ON `portal_notes` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `profile_exceptions`
--

CREATE TABLE `profile_exceptions` (
  `profile_id` decimal(10,0) DEFAULT NULL,
  `modname` varchar(255) DEFAULT NULL,
  `can_use` varchar(1) DEFAULT NULL,
  `can_edit` varchar(1) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `profile_exceptions`
--

INSERT INTO `profile_exceptions` (`profile_id`, `modname`, `can_use`, `can_edit`, `last_updated`, `updated_by`) VALUES
(2, 'students/Student.php&category_id=6', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'students/Student.php&category_id=7', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'students/Student.php&category_id=6', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'students/Student.php&category_id=6', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'users/User.php&category_id=5', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'schoolsetup/Schools.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'schoolsetup/Calendar.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'students/Student.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'students/Student.php&category_id=1', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'students/Student.php&category_id=3', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'students/ChangePassword.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'scheduling/ViewSchedule.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'scheduling/PrintSchedules.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'scheduling/Requests.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(3, 'grades/StudentGrades.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'grades/FinalGrades.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'grades/ReportCards.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'grades/Transcripts.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'grades/GPARankList.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'attendance/StudentSummary.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'attendance/DailySummary.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'eligibility/Student.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'eligibility/StudentList.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'schoolsetup/Schools.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'schoolsetup/MarkingPeriods.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'schoolsetup/Calendar.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'students/Student.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'students/AddUsers.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'students/AdvancedReport.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'students/StudentLabels.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'students/Student.php&category_id=1', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'students/Student.php&category_id=3', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'students/Student.php&category_id=4', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(2, 'users/User.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/Rooms.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(2, 'grades/Grades.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'users/Preferences.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'scheduling/Schedule.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'scheduling/PrintSchedules.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'scheduling/PrintClassLists.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'scheduling/PrintClassPictures.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'grades/InputFinalGrades.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'grades/ReportCards.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'grades/Grades.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'grades/Assignments.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'grades/AnomalousGrades.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'grades/Configuration.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'grades/ProgressReports.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'grades/StudentGrades.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'grades/FinalGrades.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'grades/ReportCardGrades.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'grades/ReportCardComments.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'attendance/TakeAttendance.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'attendance/DailySummary.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'attendance/StudentSummary.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'eligibility/EnterEligibility.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'scheduling/ViewSchedule.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'attendance/StudentSummary.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'attendance/DailySummary.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'eligibility/Student.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'eligibility/StudentList.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'schoolsetup/Schools.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'schoolsetup/Calendar.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'students/Student.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'students/Student.php&category_id=1', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'students/Student.php&category_id=3', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(4, 'users/User.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'users/User.php&category_id=1', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(4, 'users/Preferences.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'scheduling/ViewSchedule.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'scheduling/Requests.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(4, 'grades/StudentGrades.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'grades/FinalGrades.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'grades/ReportCards.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'grades/Transcripts.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'grades/GPARankList.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'users/User.php&category_id=2', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(4, 'users/User.php&category_id=3', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'schoolsetup/Courses.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'schoolsetup/CourseCatalog.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'schoolsetup/PrintCatalog.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'schoolsetup/PrintAllCourses.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'students/Student.php&category_id=5', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(4, 'students/ChangePassword.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'scheduling/StudentScheduleReport.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'grades/ParentProgressReports.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'scheduling/StudentScheduleReport.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/PortalNotes.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/MarkingPeriods.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/Calendar.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/Periods.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/GradeLevels.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/Schools.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/UploadLogo.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/Schools.php?new_school=true', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/CopySchool.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/SystemPreference.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/Courses.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/CourseCatalog.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/PrintCatalog.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/PrintCatalogGradeLevel.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/PrintAllCourses.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/TeacherReassignment.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'students/Student.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/Student.php&include=GeneralInfoInc&student_id=new', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/AssignOtherInfo.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/AddUsers.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/AdvancedReport.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/AddDrop.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/Letters.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/MailingLabels.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/StudentLabels.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/PrintStudentInfo.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/PrintStudentContactInfo.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/GoalReport.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/StudentFields.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'students/EnrollmentCodes.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/Upload.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/Upload.php?modfunc=edit', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/Student.php&category_id=1', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/Student.php&category_id=2', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/Student.php&category_id=3', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/Student.php&category_id=4', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/Student.php&category_id=5', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'users/User.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'users/User.php&staff_id=new', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'users/AddStudents.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'users/Preferences.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'users/Profiles.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'users/Exceptions.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'users/UserFields.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'users/TeacherPrograms.php?include=grades/InputFinalGrades.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'users/TeacherPrograms.php?include=grades/Grades.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'users/TeacherPrograms.php?include=grades/ProgressReports.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'users/TeacherPrograms.php?include=attendance/TakeAttendance.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'users/TeacherPrograms.php?include=attendance/Missing_Attendance.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'users/TeacherPrograms.php?include=eligibility/EnterEligibility.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'users/User.php&category_id=1', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'users/User.php&category_id=2', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'scheduling/Schedule.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'scheduling/ViewSchedule.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'scheduling/Requests.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'scheduling/MassSchedule.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'scheduling/MassRequests.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'scheduling/MassDrops.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'scheduling/PrintSchedules.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'scheduling/PrintClassLists.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'scheduling/PrintClassPictures.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'scheduling/PrintRequests.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'scheduling/ScheduleReport.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'scheduling/RequestsReport.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'scheduling/UnfilledRequests.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'scheduling/IncompleteSchedules.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'scheduling/AddDrop.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'scheduling/Scheduler.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'grades/ReportCards.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'grades/CalcGPA.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'grades/Transcripts.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'grades/TeacherCompletion.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'grades/GradeBreakdown.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'grades/FinalGrades.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'grades/GPARankList.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'grades/AdminProgressReports.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'grades/HonorRoll.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'grades/ReportCardGrades.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'grades/ReportCardComments.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'grades/HonorRollSetup.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'grades/FixGPA.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'grades/EditReportCardGrades.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'grades/EditHistoryMarkingPeriods.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'attendance/Administration.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'attendance/AddAbsences.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'attendance/AttendanceData.php?list_by_day=true', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'attendance/Percent.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'attendance/Percent.php?list_by_day=true', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'attendance/DailySummary.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'attendance/StudentSummary.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'attendance/TeacherCompletion.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'attendance/FixDailyAttendance.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'attendance/DuplicateAttendance.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'attendance/AttendanceCodes.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'eligibility/Student.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'eligibility/AddActivity.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'eligibility/StudentList.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'eligibility/TeacherCompletion.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'eligibility/Activities.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'eligibility/EntryTimes.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(5, 'tools/LogDetails.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'tools/DeleteLog.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'tools/Rollover.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(2, 'users/Staff.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/SchoolCustomFields.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/Student.php&category_id=6', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/Student.php&category_id=7', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/User.php&category_id=5', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/PortalNotes.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/Schools.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/Schools.php?new_school=true', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/CopySchool.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/MarkingPeriods.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/Calendar.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/Periods.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/GradeLevels.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/Rollover.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/Courses.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/CourseCatalog.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/PrintCatalog.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/PrintCatalogGradeLevel.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/PrintAllCourses.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/UploadLogo.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/TeacherReassignment.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/Student.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/Student.php&include=GeneralInfoInc&student_id=new', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/AssignOtherInfo.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/AddUsers.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/AdvancedReport.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/AddDrop.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/Letters.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/MailingLabels.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/StudentLabels.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/PrintStudentInfo.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/PrintStudentContactInfo.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/GoalReport.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/StudentFields.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/AddressFields.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/PeopleFields.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/EnrollmentCodes.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/Upload.php?modfunc=edit', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/Upload.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/Student.php&category_id=1', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/Student.php&category_id=3', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/Student.php&category_id=2', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/Student.php&category_id=4', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/StudentReenroll.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/EnrollmentReport.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/User.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/User.php&category_id=1', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/User.php&category_id=2', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/User.php&staff_id=new', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/AddStudents.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/Preferences.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/Profiles.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/Exceptions.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/UserFields.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/TeacherPrograms.php?include=grades/InputFinalGrades.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/TeacherPrograms.php?include=grades/Grades.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/TeacherPrograms.php?include=attendance/TakeAttendance.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/TeacherPrograms.php?include=attendance/Missing_Attendance.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/TeacherPrograms.php?include=eligibility/EnterEligibility.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/UploadUserPhoto.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/UploadUserPhoto.php?modfunc=edit', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/UserAdvancedReport.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/UserAdvancedReportStaff.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/Schedule.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/Requests.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/MassSchedule.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/MassRequests.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/MassDrops.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/ScheduleReport.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/RequestsReport.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/UnfilledRequests.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/IncompleteSchedules.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/AddDrop.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/PrintSchedules.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/PrintRequests.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/PrintClassLists.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/PrintClassPictures.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/Courses.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/Scheduler.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'scheduling/ViewSchedule.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/ReportCards.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/CalcGPA.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/Transcripts.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/TeacherCompletion.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/GradeBreakdown.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/FinalGrades.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/GPARankList.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/ReportCardGrades.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/ReportCardComments.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/FixGPA.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/EditReportCardGrades.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/EditHistoryMarkingPeriods.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/HistoricalReportCardGrades.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'attendance/Administration.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'attendance/AddAbsences.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'attendance/AttendanceData.php?list_by_day=true', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'attendance/Percent.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'attendance/Percent.php?list_by_day=true', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'attendance/DailySummary.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'attendance/StudentSummary.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'attendance/TeacherCompletion.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'attendance/DuplicateAttendance.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'attendance/AttendanceCodes.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'attendance/FixDailyAttendance.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'eligibility/Student.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'eligibility/AddActivity.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'eligibility/StudentList.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'eligibility/TeacherCompletion.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'eligibility/Activities.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'eligibility/EntryTimes.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'tools/LogDetails.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'tools/DeleteLog.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'schoolsetup/SchoolCustomFields.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'tools/Rollover.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/Upload.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/Upload.php?modfunc=edit', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/SystemPreference.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'students/Student.php&category_id=5', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/HonorRoll.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/TeacherPrograms.php?include=grades/ProgressReports.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/User.php&category_id=2', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/HonorRollSetup.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'grades/AdminProgressReports.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/Staff.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/Staff.php&staff_id=new', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/Exceptions_staff.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/StaffFields.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/Staff.php&category_id=1', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/Staff.php&category_id=2', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/Staff.php&category_id=3', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/Staff.php&category_id=4', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/Staff.php&category_id=6', 'Y', 'Y', '2019-07-28 23:26:33', NULL),
(1, 'messaging/Inbox.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'messaging/Compose.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'messaging/SentMail.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'messaging/Trash.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'messaging/Group.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(4, 'messaging/Inbox.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'messaging/Compose.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'messaging/SentMail.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'messaging/Trash.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(4, 'messaging/Group.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'messaging/Inbox.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'messaging/Compose.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'messaging/SentMail.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'messaging/Trash.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'messaging/Group.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'messaging/Inbox.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'messaging/Compose.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'messaging/SentMail.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'messaging/Trash.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(3, 'messaging/Group.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(0, 'students/Student.php&category_id=6', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/Student.php&category_id=7', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/User.php&category_id=5', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/PortalNotes.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/Schools.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/Schools.php?new_school=true', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/CopySchool.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/MarkingPeriods.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/Calendar.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/Periods.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/GradeLevels.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/Rollover.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/Courses.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/CourseCatalog.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/PrintCatalog.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/PrintCatalogGradeLevel.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/PrintAllCourses.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/UploadLogo.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/TeacherReassignment.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/Student.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/Student.php&include=GeneralInfoInc&student_id=new', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/AssignOtherInfo.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/AddUsers.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/AdvancedReport.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/AddDrop.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/Letters.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/MailingLabels.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/StudentLabels.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/PrintStudentInfo.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/PrintStudentContactInfo.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/GoalReport.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/StudentFields.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/AddressFields.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/PeopleFields.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/EnrollmentCodes.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/Upload.php?modfunc=edit', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/Upload.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/Student.php&category_id=1', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/Student.php&category_id=3', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/Student.php&category_id=2', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/Student.php&category_id=4', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/StudentReenroll.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/EnrollmentReport.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/User.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/User.php&category_id=1', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/User.php&category_id=2', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/User.php&staff_id=new', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/AddStudents.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/Preferences.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/Profiles.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/Exceptions.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/UserFields.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/TeacherPrograms.php?include=grades/InputFinalGrades.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/TeacherPrograms.php?include=grades/Grades.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/TeacherPrograms.php?include=attendance/TakeAttendance.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/TeacherPrograms.php?include=attendance/Missing_Attendance.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/TeacherPrograms.php?include=eligibility/EnterEligibility.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/UploadUserPhoto.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/UploadUserPhoto.php?modfunc=edit', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/UserAdvancedReport.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/UserAdvancedReportStaff.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/Schedule.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/Requests.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/MassSchedule.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/MassRequests.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/MassDrops.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/ScheduleReport.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/RequestsReport.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/UnfilledRequests.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/IncompleteSchedules.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/AddDrop.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/PrintSchedules.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/PrintRequests.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/PrintClassLists.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/PrintClassPictures.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/Courses.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/Scheduler.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'scheduling/ViewSchedule.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/ReportCards.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/CalcGPA.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/Transcripts.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/TeacherCompletion.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/GradeBreakdown.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/FinalGrades.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/GPARankList.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/ReportCardGrades.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/ReportCardComments.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/FixGPA.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/EditReportCardGrades.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/EditHistoryMarkingPeriods.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/HistoricalReportCardGrades.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'attendance/Administration.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'attendance/AddAbsences.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'attendance/AttendanceData.php?list_by_day=true', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'attendance/Percent.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'attendance/Percent.php?list_by_day=true', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'attendance/DailySummary.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'attendance/StudentSummary.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'attendance/TeacherCompletion.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'attendance/DuplicateAttendance.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'attendance/AttendanceCodes.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'attendance/FixDailyAttendance.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'eligibility/Student.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'eligibility/AddActivity.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'eligibility/StudentList.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'eligibility/TeacherCompletion.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'eligibility/Activities.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'eligibility/EntryTimes.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'tools/LogDetails.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'tools/DeleteLog.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'tools/Backup.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'tools/Rollover.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/Upload.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/Upload.php?modfunc=edit', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/SystemPreference.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'students/Student.php&category_id=5', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/HonorRoll.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/TeacherPrograms.php?include=grades/ProgressReports.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/User.php&category_id=2', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/HonorRollSetup.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/AdminProgressReports.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/Staff.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/Staff.php&staff_id=new', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/Exceptions_staff.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/StaffFields.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/Staff.php&category_id=1', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/Staff.php&category_id=2', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/Staff.php&category_id=3', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/Staff.php&category_id=4', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/Staff.php&category_id=6', 'Y', 'Y', '2019-07-28 23:26:33', NULL),
(0, 'schoolsetup/SchoolCustomFields.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'messaging/Inbox.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'messaging/Compose.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'messaging/SentMail.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'messaging/Trash.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'messaging/Group.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/Rooms.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/school_specific_standards.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/TeacherPrograms.php?include=grades/AdminProgressReports.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'tools/Reports.php?func=Basic', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'tools/Reports.php?func=Ins_r', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'tools/Reports.php?func=Ins_cf', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/us_common_standards.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/EffortGradeLibrary.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'grades/EffortGradeSetup.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(4, 'scheduling/PrintSchedules.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(0, 'users/TeacherPrograms.php?include=attendance/MissingAttendance.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(0, 'users/Staff.php&category_id=5', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'schoolsetup/Rooms.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/TeacherPrograms.php?include=attendance/MissingAttendance.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(1, 'users/Staff.php&category_id=5', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'students/EnrollmentReport.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'users/TeacherPrograms.php?include=attendance/MissingAttendance.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'messaging/Inbox.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'messaging/Compose.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'messaging/SentMail.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'messaging/Trash.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'messaging/Group.php', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(2, 'users/Staff.php&category_id=1', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(2, 'users/Staff.php&category_id=2', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(2, 'users/Staff.php&category_id=3', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(2, 'users/Staff.php&category_id=4', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(2, 'users/Staff.php&category_id=5', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(2, 'users/Staff.php&category_id=6', 'Y', 'Y', '2019-07-28 23:26:33', NULL),
(4, 'grades/ParentProgressReports.php', 'Y', NULL, '2019-07-28 19:26:33', NULL),
(0, 'schoolsetup/Sections.php', 'Y', 'Y', '2019-07-26 01:53:00', NULL),
(1, 'schoolsetup/Sections.php', 'Y', 'Y', '2019-07-26 01:53:25', NULL),
(0, 'tools/DataImport.php', 'Y', 'Y', '2019-07-26 01:53:25', NULL),
(1, 'tools/DataImport.php', 'Y', 'Y', '2019-07-26 01:53:25', NULL),
(0, 'tools/GenerateApi.php', 'Y', 'Y', '2020-11-03 05:34:02', NULL),
(1, 'tools/GenerateApi.php', 'Y', 'Y', '2019-08-05 02:33:56', NULL),
(0, 'scheduling/SchoolwideScheduleReport.php', 'Y', 'Y', '2022-09-27 13:54:07', NULL),
(1, 'scheduling/SchoolwideScheduleReport.php', 'Y', 'Y', '2022-09-27 13:54:07', NULL);

--
-- Triggers `profile_exceptions`
--
DELIMITER $$
CREATE TRIGGER `profile_exceptions_updated_by_before_insert` BEFORE INSERT ON `profile_exceptions` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `profile_exceptions_updated_by_before_update` BEFORE UPDATE ON `profile_exceptions` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `program_config`
--

CREATE TABLE `program_config` (
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `program` varchar(255) DEFAULT NULL,
  `title` varchar(100) DEFAULT NULL,
  `value` varchar(100) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `program_config`
--

INSERT INTO `program_config` (`syear`, `school_id`, `program`, `title`, `value`, `last_updated`, `updated_by`) VALUES
(2025, NULL, 'Currency', 'US Dollar (USD)', '1', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'British Pound (GBP)', '2', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Euro (EUR)', '3', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Canadian Dollar (CAD)', '4', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Australian Dollar (AUD)', '5', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Brazilian Real (BRL)', '6', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Chinese Yuan Renminbi (CNY)', '7', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Danish Krone (DKK)', '8', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Japanese Yen (JPY)', '9', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Indian Rupee (INR)', '10', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Indonesian Rupiah (IDR)', '11', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Korean Won  (KRW)', '12', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Malaysian Ringit (MYR)', '13', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Mexican Peso (MXN)', '14', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'New Zealand Dollar (NZD)', '15', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Norwegian Krone  (NOK)', '16', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Pakistan Rupee  (PKR)', '17', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Philippino Peso (PHP)', '18', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Saudi Riyal (SAR)', '19', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Singapore Dollar (SGD)', '20', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'South African Rand  (ZAR)', '21', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Swedish Krona  (SEK)', '22', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Swiss Franc  (CHF)', '23', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Thai Bhat  (THB)', '24', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'Turkish Lira  (TRY)', '25', '2019-07-28 22:26:33', NULL),
(2025, NULL, 'Currency', 'United Arab Emirates Dirham (AED)', '26', '2019-07-28 22:26:33', NULL),
(2025, 1, 'MissingAttendance', 'LAST_UPDATE', '2026-01-23', '2026-01-23 05:02:26', NULL),
(2025, 1, 'eligibility', 'START_DAY', '1', '2025-10-25 07:54:26', NULL),
(2025, 1, 'eligibility', 'START_HOUR', '8', '2025-10-25 07:54:26', NULL),
(2025, 1, 'eligibility', 'START_MINUTE', '00', '2025-10-25 07:54:26', NULL),
(2025, 1, 'eligibility', 'START_M', 'AM', '2025-10-25 07:54:26', NULL),
(2025, 1, 'eligibility', 'END_DAY', '5', '2025-10-25 07:54:26', NULL),
(2025, 1, 'eligibility', 'END_HOUR', '16', '2025-10-25 07:54:26', NULL),
(2025, 1, 'eligibility', 'END_MINUTE', '00', '2025-10-25 07:54:26', NULL),
(2025, 1, 'eligibility', 'END_M', 'PM', '2025-10-25 07:54:26', NULL),
(2025, 1, 'UPDATENOTIFY', 'display', 'Y', '2025-10-25 07:54:26', NULL),
(2025, 1, 'UPDATENOTIFY', 'display_school', 'Y', '2025-10-25 07:54:26', NULL),
(2025, 1, 'SeatFill', 'LAST_UPDATE', '2026-04-27', '2026-04-27 14:56:47', '5'),
(2026, 2, 'MissingAttendance', 'LAST_UPDATE', '2026-01-23', '2026-01-23 05:02:26', NULL),
(2026, 2, 'eligibility', 'START_DAY', '1', '2026-01-23 05:02:26', NULL),
(2026, 2, 'eligibility', 'START_HOUR', '8', '2026-01-23 05:02:26', NULL),
(2026, 2, 'eligibility', 'START_MINUTE', '00', '2026-01-23 05:02:26', NULL),
(2026, 2, 'eligibility', 'START_M', 'AM', '2026-01-23 05:02:26', NULL),
(2026, 2, 'eligibility', 'END_DAY', '5', '2026-01-23 05:02:26', NULL),
(2026, 2, 'eligibility', 'END_HOUR', '16', '2026-01-23 05:02:26', NULL),
(2026, 2, 'eligibility', 'END_MINUTE', '00', '2026-01-23 05:02:26', NULL),
(2026, 2, 'eligibility', 'END_M', 'PM', '2026-01-23 05:02:26', NULL),
(2026, 2, 'UPDATENOTIFY', 'display', 'Y', '2026-01-23 05:02:26', NULL),
(2026, 2, 'UPDATENOTIFY', 'display_school', 'Y', '2026-01-23 05:02:26', NULL),
(2026, 2, 'SeatFill', 'LAST_UPDATE', '2026-01-23', '2026-01-23 05:02:26', NULL);

--
-- Triggers `program_config`
--
DELIMITER $$
CREATE TRIGGER `program_config_updated_by_before_insert` BEFORE INSERT ON `program_config` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `program_config_updated_by_before_update` BEFORE UPDATE ON `program_config` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `program_user_config`
--

CREATE TABLE `program_user_config` (
  `user_id` decimal(10,0) NOT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `program` varchar(255) DEFAULT NULL,
  `title` varchar(100) DEFAULT NULL,
  `value` varchar(100) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `program_user_config`
--

INSERT INTO `program_user_config` (`user_id`, `school_id`, `program`, `title`, `value`, `last_updated`, `updated_by`) VALUES
(1, NULL, 'Preferences', 'THEME', 'blue', '2019-07-28 20:56:33', NULL),
(1, NULL, 'Preferences', 'MONTH', 'M', '2019-07-28 20:56:33', NULL),
(1, NULL, 'Preferences', 'DAY', 'j', '2019-07-28 20:56:33', NULL),
(1, NULL, 'Preferences', 'YEAR', 'Y', '2019-07-28 20:56:33', NULL),
(1, NULL, 'Preferences', 'HIDDEN', 'Y', '2019-07-28 20:56:33', NULL),
(1, NULL, 'Preferences', 'CURRENCY', '1', '2019-07-28 20:56:33', NULL),
(1, NULL, 'Preferences', 'HIDE_ALERTS', 'N', '2019-07-28 20:56:33', NULL),
(2, 1, 'Gradebook', 'ROUNDING', NULL, '2020-08-12 00:58:51', NULL),
(2, 1, 'Gradebook', 'COMMENT_A', NULL, '2020-08-12 00:58:51', NULL),
(2, 1, 'Gradebook', 'SEM-16', NULL, '2020-08-12 00:58:51', NULL),
(2, 1, 'Gradebook', 'SEM-17', NULL, '2020-08-12 00:58:51', NULL),
(2, 1, 'Gradebook', 'SEM-E13', NULL, '2020-08-12 00:58:51', NULL),
(2, 1, 'Gradebook', 'ROUNDING', NULL, '2020-08-12 01:27:03', NULL),
(2, 1, 'Gradebook', 'COMMENT_A', NULL, '2020-08-12 01:27:03', NULL),
(2, 1, 'Gradebook', 'SEM-16', NULL, '2020-08-12 01:27:03', NULL),
(2, 1, 'Gradebook', 'SEM-17', NULL, '2020-08-12 01:27:03', NULL),
(2, 1, 'Gradebook', 'SEM-E13', NULL, '2020-08-12 01:27:03', NULL),
(2, 1, 'Gradebook', 'ROUNDING', NULL, '2020-08-12 01:27:21', NULL),
(2, 1, 'Gradebook', 'ASSIGNMENT_SORTING', 'ASSIGNMENT_ID_1', '2020-08-12 01:27:21', NULL),
(2, 1, 'Gradebook', 'ANOMALOUS_MAX', '100_1', '2020-08-12 01:27:21', NULL),
(2, 1, 'Gradebook', 'LATENCY', '0_1', '2020-08-12 01:27:21', NULL),
(2, 1, 'Gradebook', 'COMMENT_A', NULL, '2020-08-12 01:27:21', NULL),
(2, 1, 'Gradebook', 'Q-14', NULL, '2020-08-12 01:27:21', NULL),
(2, 1, 'Gradebook', 'Q-15', NULL, '2020-08-12 01:27:21', NULL),
(2, 1, 'Gradebook', 'Q-16', NULL, '2020-08-12 01:27:21', NULL),
(2, 1, 'Gradebook', 'Q-17', NULL, '2020-08-12 01:27:21', NULL),
(2, 1, 'Gradebook', 'SEM-16', NULL, '2020-08-12 01:27:21', NULL),
(2, 1, 'Gradebook', 'SEM-17', NULL, '2020-08-12 01:27:21', NULL),
(2, 1, 'Gradebook', 'SEM-E13', NULL, '2020-08-12 01:27:21', NULL),
(2, 1, 'Gradebook', 'ROUNDING', NULL, '2020-08-12 01:28:25', NULL),
(2, 1, 'Gradebook', 'ASSIGNMENT_SORTING', 'ASSIGNMENT_ID_2', '2020-08-12 01:28:25', NULL),
(2, 1, 'Gradebook', 'WEIGHT', 'Y_2', '2020-08-12 01:28:25', NULL),
(2, 1, 'Gradebook', 'ANOMALOUS_MAX', '100_2', '2020-08-12 01:28:25', NULL),
(2, 1, 'Gradebook', 'LATENCY', '0_2', '2020-08-12 01:28:25', NULL),
(2, 1, 'Gradebook', 'COMMENT_A', NULL, '2020-08-12 01:28:25', NULL),
(2, 1, 'Gradebook', 'Q-14', '100_2', '2020-08-12 01:28:25', NULL),
(2, 1, 'Gradebook', 'Q-15', '100_2', '2020-08-12 01:28:25', NULL),
(2, 1, 'Gradebook', 'Q-16', '100_2', '2020-08-12 01:28:25', NULL),
(2, 1, 'Gradebook', 'Q-17', '100_2', '2020-08-12 01:28:25', NULL),
(2, 1, 'Gradebook', 'SEM-16', NULL, '2020-08-12 01:28:25', NULL),
(2, 1, 'Gradebook', 'SEM-17', NULL, '2020-08-12 01:28:25', NULL),
(2, 1, 'Gradebook', 'SEM-E13', NULL, '2020-08-12 01:28:25', NULL),
(2, 1, 'Gradebook', 'ROUNDING', NULL, '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'ASSIGNMENT_SORTING', 'ASSIGNMENT_ID_18', '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'WEIGHT', 'Y_18', '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'ANOMALOUS_MAX', '100_18', '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'LATENCY', '0_18', '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'COMMENT_A', NULL, '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'Q-14', '100_18', '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'Q-15', '100_18', '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'Q-16', '100_18', '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'Q-17', '100_18', '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'SEM-14', '40_18', '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'SEM-15', '40_18', '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'SEM-E12', '20_18', '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'SEM-16', '40_18', '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'SEM-17', '40_18', '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'SEM-E13', '20_18', '2020-08-12 04:51:28', NULL),
(2, 1, 'Gradebook', 'ROUNDING', NULL, '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'ASSIGNMENT_SORTING', 'ASSIGNMENT_ID_19', '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'WEIGHT', 'Y_19', '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'ANOMALOUS_MAX', '100_19', '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'LATENCY', '0_19', '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'COMMENT_A', NULL, '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'Q-14', '100_19', '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'Q-15', '100_19', '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'Q-16', '100_19', '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'Q-17', '100_19', '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'SEM-14', '40_19', '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'SEM-15', '40_19', '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'SEM-E12', '20_19', '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'SEM-16', '40_19', '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'SEM-17', '40_19', '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'SEM-E13', '20_19', '2020-08-12 19:08:43', NULL),
(2, 1, 'Gradebook', 'ROUNDING', NULL, '2021-08-08 04:16:52', NULL),
(2, 1, 'Gradebook', 'COMMENT_A', NULL, '2021-08-08 04:16:52', NULL),
(2, 1, 'Gradebook', 'ROUNDING', NULL, '2021-08-08 04:17:17', NULL),
(2, 1, 'Gradebook', 'COMMENT_A', NULL, '2021-08-08 04:17:17', NULL),
(2, 1, 'Gradebook', 'ROUNDING', NULL, '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'ASSIGNMENT_SORTING', 'ASSIGNMENT_ID_28', '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'WEIGHT', 'Y_28', '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'DEFAULT_ASSIGNED', 'Y_28', '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'ANOMALOUS_MAX', '100_28', '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'LATENCY', '0_28', '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'COMMENT_A', NULL, '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'Q-21', '100_28', '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'Q-22', '100_28', '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'Q-23', '100_28', '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'Q-24', '100_28', '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'SEM-21', '40_28', '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'SEM-22', '40_28', '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'SEM-E19', '20_28', '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'SEM-23', '40_28', '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'SEM-24', '40_28', '2021-08-08 04:17:31', NULL),
(2, 1, 'Gradebook', 'SEM-E20', '20_28', '2021-08-08 04:17:31', NULL);

--
-- Triggers `program_user_config`
--
DELIMITER $$
CREATE TRIGGER `program_user_config_updated_by_before_insert` BEFORE INSERT ON `program_user_config` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `program_user_config_updated_by_before_update` BEFORE UPDATE ON `program_user_config` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `report_card_comments`
--

CREATE TABLE `report_card_comments` (
  `id` int(8) NOT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `course_id` decimal(10,0) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `title` text DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `report_card_comments`
--
DELIMITER $$
CREATE TRIGGER `report_card_comments_updated_by_before_insert` BEFORE INSERT ON `report_card_comments` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `report_card_comments_updated_by_before_update` BEFORE UPDATE ON `report_card_comments` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `report_card_grades`
--

CREATE TABLE `report_card_grades` (
  `id` int(8) NOT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `title` varchar(15) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `gpa_value` decimal(4,2) DEFAULT NULL,
  `break_off` decimal(10,0) DEFAULT NULL,
  `comment` longtext DEFAULT NULL,
  `grade_scale_id` decimal(10,0) DEFAULT NULL,
  `unweighted_gp` decimal(4,2) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `report_card_grades`
--

INSERT INTO `report_card_grades` (`id`, `syear`, `school_id`, `title`, `sort_order`, `gpa_value`, `break_off`, `comment`, `grade_scale_id`, `unweighted_gp`, `last_updated`, `updated_by`) VALUES
(1, 2025, 1, 'A', 1, 0.00, 90, NULL, 1, 4.00, '2025-12-22 00:41:21', NULL),
(2, 2025, 1, 'B', 2, 0.00, 80, NULL, 1, 3.00, '2025-12-22 00:41:21', NULL),
(3, 2025, 1, 'C', 3, 0.00, 70, NULL, 1, 2.00, '2025-12-22 00:41:21', NULL),
(4, 2025, 1, 'D', 4, 0.00, 60, NULL, 1, 1.00, '2025-12-22 00:41:21', NULL),
(5, 2025, 1, 'F', 5, 0.00, 0, NULL, 1, 0.00, '2025-12-22 00:41:21', NULL),
(6, 2025, 1, 'Inc.', 6, 0.00, 0, NULL, 1, 0.00, '2025-12-22 00:41:21', NULL);

--
-- Triggers `report_card_grades`
--
DELIMITER $$
CREATE TRIGGER `report_card_grades_updated_by_before_insert` BEFORE INSERT ON `report_card_grades` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `report_card_grades_updated_by_before_update` BEFORE UPDATE ON `report_card_grades` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `report_card_grade_scales`
--

CREATE TABLE `report_card_grade_scales` (
  `id` int(8) NOT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) NOT NULL,
  `title` varchar(25) DEFAULT NULL,
  `comment` varchar(100) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `rollover_id` decimal(10,0) DEFAULT NULL,
  `gp_scale` decimal(10,3) DEFAULT NULL,
  `gpa_cal` enum('Y','N') NOT NULL DEFAULT 'Y',
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `report_card_grade_scales`
--

INSERT INTO `report_card_grade_scales` (`id`, `syear`, `school_id`, `title`, `comment`, `sort_order`, `rollover_id`, `gp_scale`, `gpa_cal`, `last_updated`, `updated_by`) VALUES
(1, 2025, 1, 'Main', NULL, 1, NULL, 4.000, 'Y', '2025-12-22 00:41:21', NULL);

--
-- Triggers `report_card_grade_scales`
--
DELIMITER $$
CREATE TRIGGER `report_card_grade_scales_updated_by_before_insert` BEFORE INSERT ON `report_card_grade_scales` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `report_card_grade_scales_updated_by_before_update` BEFORE UPDATE ON `report_card_grade_scales` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `rooms`
--

CREATE TABLE `rooms` (
  `room_id` int(11) NOT NULL,
  `school_id` int(11) NOT NULL,
  `title` varchar(50) NOT NULL,
  `capacity` int(11) DEFAULT NULL,
  `description` text DEFAULT NULL,
  `sort_order` int(11) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `rooms`
--

INSERT INTO `rooms` (`room_id`, `school_id`, `title`, `capacity`, `description`, `sort_order`, `last_updated`, `updated_by`) VALUES
(1, 1, 'Lang 1', 30, ' ', 1, '2025-10-24 21:12:29', NULL),
(2, 1, 'Lang 2', 30, ' ', 2, '2025-10-24 21:12:36', NULL),
(3, 1, 'Social Studies 1', 30, ' ', 3, '2025-10-24 21:12:43', NULL),
(4, 1, 'Social Studies 2', 30, ' ', 4, '2025-10-24 21:12:51', NULL),
(5, 1, 'Math 1', 30, ' ', 5, '2025-10-24 21:12:58', NULL),
(6, 1, 'Math 2', 30, ' ', 6, '2025-10-24 21:13:06', NULL),
(7, 1, 'Ground Hall', 60, ' ', 7, '2025-10-24 21:13:27', NULL),
(8, 1, 'Science 1', 30, ' ', 8, '2025-10-24 21:13:34', NULL);

--
-- Triggers `rooms`
--
DELIMITER $$
CREATE TRIGGER `rooms_updated_by_before_insert` BEFORE INSERT ON `rooms` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `rooms_updated_by_before_update` BEFORE UPDATE ON `rooms` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `schedule`
--

CREATE TABLE `schedule` (
  `syear` decimal(4,0) NOT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `student_id` decimal(10,0) NOT NULL,
  `start_date` date NOT NULL,
  `end_date` date DEFAULT NULL,
  `modified_date` date DEFAULT NULL,
  `modified_by` varchar(255) DEFAULT NULL,
  `course_id` decimal(10,0) NOT NULL,
  `course_weight` varchar(10) DEFAULT NULL,
  `course_period_id` decimal(10,0) NOT NULL,
  `mp` varchar(3) DEFAULT NULL,
  `marking_period_id` int(11) DEFAULT NULL,
  `scheduler_lock` varchar(1) DEFAULT NULL,
  `dropped` varchar(1) DEFAULT 'N',
  `id` int(8) NOT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `schedule`
--

INSERT INTO `schedule` (`syear`, `school_id`, `student_id`, `start_date`, `end_date`, `modified_date`, `modified_by`, `course_id`, `course_weight`, `course_period_id`, `mp`, `marking_period_id`, `scheduler_lock`, `dropped`, `id`, `last_updated`, `updated_by`) VALUES
(2025, 1, 1, '2025-08-04', '2026-05-29', NULL, '1', 1, NULL, 1, 'FY', 1, NULL, 'N', 1, '2025-10-27 06:46:39', NULL),
(2025, 1, 1, '2025-08-04', '2025-12-19', NULL, '1', 2, NULL, 2, 'SEM', 12, NULL, 'N', 2, '2025-10-27 06:57:15', NULL),
(2025, 1, 3, '2025-08-04', '2026-05-29', NULL, '1', 4, NULL, 4, 'FY', 1, NULL, 'N', 3, '2025-10-27 06:57:34', NULL),
(2025, 1, 2, '2025-08-04', '2026-05-29', NULL, '1', 1, NULL, 1, 'FY', 1, NULL, 'N', 4, '2025-10-27 08:31:59', NULL),
(2025, 1, 7, '2025-08-04', '2026-05-29', NULL, '1', 4, NULL, 4, 'FY', 1, NULL, 'N', 5, '2025-10-27 08:52:54', NULL),
(2025, 1, 3, '2025-08-04', '2026-05-29', NULL, '1', 1, NULL, 1, 'FY', 1, NULL, 'N', 6, '2025-10-27 08:53:42', NULL),
(2025, 1, 1, '2026-02-18', '2026-05-29', '2026-02-18', '1', 3, NULL, 3, 'FY', 1, NULL, 'N', 7, '2026-02-18 08:32:33', '1'),
(2025, 1, 2, '2026-02-18', '2026-05-29', '2026-02-18', '1', 3, NULL, 3, 'FY', 1, NULL, 'N', 8, '2026-02-18 08:32:33', '1'),
(2025, 1, 3, '2026-02-18', '2026-05-29', '2026-02-18', '1', 3, NULL, 3, 'FY', 1, NULL, 'N', 9, '2026-02-18 08:32:33', '1'),
(2025, 1, 4, '2026-02-18', '2026-05-29', '2026-02-18', '1', 3, NULL, 3, 'FY', 1, NULL, 'N', 10, '2026-02-18 08:32:33', '1'),
(2025, 1, 5, '2026-02-18', '2026-05-29', '2026-02-18', '1', 3, NULL, 3, 'FY', 1, NULL, 'N', 11, '2026-02-18 08:32:33', '1'),
(2025, 1, 6, '2026-02-18', '2026-05-29', '2026-02-18', '1', 3, NULL, 3, 'FY', 1, NULL, 'N', 12, '2026-02-18 08:32:33', '1'),
(2025, 1, 7, '2026-02-18', '2026-05-29', '2026-02-18', '1', 3, NULL, 3, 'FY', 1, NULL, 'N', 13, '2026-02-18 08:32:33', '1'),
(2025, 1, 8, '2026-02-18', '2026-05-29', '2026-02-18', '1', 3, NULL, 3, 'FY', 1, NULL, 'N', 14, '2026-02-18 08:32:33', '1'),
(2025, 1, 9, '2026-02-18', '2026-05-29', '2026-02-18', '1', 3, NULL, 3, 'FY', 1, NULL, 'N', 15, '2026-02-18 08:32:33', '1'),
(2025, 1, 10, '2026-02-18', '2026-05-29', '2026-02-18', '1', 3, NULL, 3, 'FY', 1, NULL, 'N', 16, '2026-02-18 08:32:33', '1'),
(2025, 1, 11, '2026-02-18', '2026-05-29', '2026-02-18', '1', 3, NULL, 3, 'FY', 1, NULL, 'N', 17, '2026-02-18 08:32:33', '1'),
(2025, 1, 12, '2026-02-18', '2026-05-29', '2026-02-18', '1', 3, NULL, 3, 'FY', 1, NULL, 'N', 18, '2026-02-18 08:32:33', '1'),
(2025, 1, 13, '2026-02-18', '2026-05-29', '2026-02-18', '1', 3, NULL, 3, 'FY', 1, NULL, 'N', 19, '2026-02-18 08:32:33', '1'),
(2025, 1, 14, '2026-02-18', '2026-05-29', '2026-02-18', '1', 3, NULL, 3, 'FY', 1, NULL, 'N', 20, '2026-02-18 08:32:33', '1'),
(2025, 1, 15, '2026-02-18', '2026-05-29', '2026-02-18', '1', 3, NULL, 3, 'FY', 1, NULL, 'N', 21, '2026-02-18 08:32:33', '1'),
(2025, 1, 1, '2026-02-18', '2026-05-29', '2026-02-18', '1', 11, NULL, 5, 'FY', 1, NULL, 'N', 22, '2026-02-18 08:34:54', '1'),
(2025, 1, 2, '2026-02-18', '2026-05-29', '2026-02-18', '1', 11, NULL, 5, 'FY', 1, NULL, 'N', 23, '2026-02-18 08:34:54', '1'),
(2025, 1, 3, '2026-02-18', '2026-05-29', '2026-02-18', '1', 11, NULL, 5, 'FY', 1, NULL, 'N', 24, '2026-02-18 08:34:54', '1'),
(2025, 1, 4, '2026-02-18', '2026-05-29', '2026-02-18', '1', 11, NULL, 5, 'FY', 1, NULL, 'N', 25, '2026-02-18 08:34:54', '1'),
(2025, 1, 5, '2026-02-18', '2026-05-29', '2026-02-18', '1', 11, NULL, 5, 'FY', 1, NULL, 'N', 26, '2026-02-18 08:34:54', '1'),
(2025, 1, 6, '2026-02-18', '2026-05-29', '2026-02-18', '1', 11, NULL, 5, 'FY', 1, NULL, 'N', 27, '2026-02-18 08:34:54', '1'),
(2025, 1, 7, '2026-02-18', '2026-05-29', '2026-02-18', '1', 11, NULL, 5, 'FY', 1, NULL, 'N', 28, '2026-02-18 08:34:54', '1'),
(2025, 1, 8, '2026-02-18', '2026-05-29', '2026-02-18', '1', 11, NULL, 5, 'FY', 1, NULL, 'N', 29, '2026-02-18 08:34:54', '1'),
(2025, 1, 9, '2026-02-18', '2026-05-29', '2026-02-18', '1', 11, NULL, 5, 'FY', 1, NULL, 'N', 30, '2026-02-18 08:34:54', '1'),
(2025, 1, 10, '2026-02-18', '2026-05-29', '2026-02-18', '1', 11, NULL, 5, 'FY', 1, NULL, 'N', 31, '2026-02-18 08:34:54', '1'),
(2025, 1, 11, '2026-02-18', '2026-05-29', '2026-02-18', '1', 11, NULL, 5, 'FY', 1, NULL, 'N', 32, '2026-02-18 08:34:54', '1'),
(2025, 1, 12, '2026-02-18', '2026-05-29', '2026-02-18', '1', 11, NULL, 5, 'FY', 1, NULL, 'N', 33, '2026-02-18 08:34:54', '1'),
(2025, 1, 13, '2026-02-18', '2026-05-29', '2026-02-18', '1', 11, NULL, 5, 'FY', 1, NULL, 'N', 34, '2026-02-18 08:34:54', '1'),
(2025, 1, 14, '2026-02-18', '2026-05-29', '2026-02-18', '1', 11, NULL, 5, 'FY', 1, NULL, 'N', 35, '2026-02-18 08:34:54', '1'),
(2025, 1, 15, '2026-02-18', '2026-05-29', '2026-02-18', '1', 11, NULL, 5, 'FY', 1, NULL, 'N', 36, '2026-02-18 08:34:54', '1'),
(2025, 1, 20, '2026-02-27', NULL, NULL, NULL, 11, NULL, 5, NULL, NULL, NULL, 'N', 37, '2026-02-27 06:37:33', NULL);

--
-- Triggers `schedule`
--
DELIMITER $$
CREATE TRIGGER `schedule_updated_by_before_insert` BEFORE INSERT ON `schedule` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `schedule_updated_by_before_update` BEFORE UPDATE ON `schedule` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `td_schedule` AFTER DELETE ON `schedule` FOR EACH ROW BEGIN
         UPDATE course_periods SET filled_seats=filled_seats-1 WHERE course_period_id=OLD.course_period_id AND OLD.dropped='N';
 	CALL ATTENDANCE_CALC(OLD.course_period_id);
 END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `ti_schdule` AFTER INSERT ON `schedule` FOR EACH ROW BEGIN
         UPDATE course_periods SET filled_seats=filled_seats+1 WHERE course_period_id=NEW.course_period_id;
 	CALL ATTENDANCE_CALC(NEW.course_period_id);
 END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `tu_schedule` AFTER UPDATE ON `schedule` FOR EACH ROW CALL ATTENDANCE_CALC(NEW.course_period_id)
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `schedule_requests`
--

CREATE TABLE `schedule_requests` (
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `request_id` int(8) NOT NULL,
  `student_id` decimal(10,0) DEFAULT NULL,
  `subject_id` decimal(10,0) DEFAULT NULL,
  `course_id` decimal(10,0) DEFAULT NULL,
  `course_weight` varchar(10) DEFAULT NULL,
  `marking_period_id` int(11) DEFAULT NULL,
  `priority` decimal(10,0) DEFAULT NULL,
  `with_teacher_id` decimal(10,0) DEFAULT NULL,
  `not_teacher_id` decimal(10,0) DEFAULT NULL,
  `with_period_id` decimal(10,0) DEFAULT NULL,
  `not_period_id` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `schedule_requests`
--
DELIMITER $$
CREATE TRIGGER `schedule_requests_updated_by_before_insert` BEFORE INSERT ON `schedule_requests` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `schedule_requests_updated_by_before_update` BEFORE UPDATE ON `schedule_requests` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `schools`
--

CREATE TABLE `schools` (
  `id` int(8) NOT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `title` varchar(100) DEFAULT NULL,
  `address` varchar(100) DEFAULT NULL,
  `city` varchar(100) DEFAULT NULL,
  `state` varchar(100) DEFAULT NULL,
  `zipcode` varchar(255) DEFAULT NULL,
  `area_code` decimal(3,0) DEFAULT NULL,
  `phone` varchar(30) DEFAULT NULL,
  `principal` varchar(100) DEFAULT NULL,
  `www_address` varchar(100) DEFAULT NULL,
  `e_mail` varchar(100) DEFAULT NULL,
  `reporting_gp_scale` decimal(10,3) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `schools`
--

INSERT INTO `schools` (`id`, `syear`, `title`, `address`, `city`, `state`, `zipcode`, `area_code`, `phone`, `principal`, `www_address`, `e_mail`, `reporting_gp_scale`, `last_updated`, `updated_by`) VALUES
(1, 2025, 'Greenwood International School', '2456 Elm Street', 'Springfield', 'USA', 'IL 62704', NULL, NULL, NULL, NULL, NULL, 4.000, '2025-10-25 08:25:23', NULL),
(2, 2026, 'SRM', '', '', '', '', NULL, NULL, '', '', NULL, NULL, '2020-01-22 00:26:33', NULL);

--
-- Triggers `schools`
--
DELIMITER $$
CREATE TRIGGER `schools_updated_by_before_insert` BEFORE INSERT ON `schools` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `schools_updated_by_before_update` BEFORE UPDATE ON `schools` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `school_calendars`
--

CREATE TABLE `school_calendars` (
  `school_id` decimal(10,0) DEFAULT NULL,
  `title` varchar(100) DEFAULT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `calendar_id` int(8) NOT NULL,
  `default_calendar` varchar(1) DEFAULT NULL,
  `days` varchar(7) DEFAULT NULL,
  `rollover_id` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `school_calendars`
--

INSERT INTO `school_calendars` (`school_id`, `title`, `syear`, `calendar_id`, `default_calendar`, `days`, `rollover_id`, `last_updated`, `updated_by`) VALUES
(1, 'Main Calendar 2025_2026', 2025, 1, NULL, 'MTWHF', NULL, '2025-10-25 08:07:56', NULL);

--
-- Triggers `school_calendars`
--
DELIMITER $$
CREATE TRIGGER `school_calendars_updated_by_before_insert` BEFORE INSERT ON `school_calendars` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `school_calendars_updated_by_before_update` BEFORE UPDATE ON `school_calendars` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `school_custom_fields`
--

CREATE TABLE `school_custom_fields` (
  `id` int(8) NOT NULL,
  `school_id` int(11) NOT NULL,
  `type` varchar(10) DEFAULT NULL,
  `search` varchar(1) DEFAULT NULL,
  `title` varchar(30) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `select_options` varchar(10000) DEFAULT NULL,
  `category_id` decimal(10,0) DEFAULT NULL,
  `system_field` char(1) DEFAULT NULL,
  `required` varchar(1) DEFAULT NULL,
  `default_selection` varchar(255) DEFAULT NULL,
  `hide` varchar(1) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `school_custom_fields`
--
DELIMITER $$
CREATE TRIGGER `school_custom_fields_updated_by_before_insert` BEFORE INSERT ON `school_custom_fields` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `school_custom_fields_updated_by_before_update` BEFORE UPDATE ON `school_custom_fields` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `school_gradelevels`
--

CREATE TABLE `school_gradelevels` (
  `id` int(8) NOT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `short_name` varchar(5) DEFAULT NULL,
  `title` varchar(50) DEFAULT NULL,
  `next_grade_id` decimal(10,0) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `school_gradelevels`
--

INSERT INTO `school_gradelevels` (`id`, `school_id`, `short_name`, `title`, `next_grade_id`, `sort_order`, `last_updated`, `updated_by`) VALUES
(1, 1, '9', '9th Grade', 2, 1, '2025-10-24 18:00:00', NULL),
(2, 1, '10', '10th Grade', 3, 2, '2025-10-24 18:00:00', NULL),
(3, 1, '11', '11th Grade', 4, 3, '2025-10-24 18:00:00', NULL),
(4, 1, '12', '12th Grade', NULL, 4, '2025-10-24 18:00:00', NULL);

--
-- Triggers `school_gradelevels`
--
DELIMITER $$
CREATE TRIGGER `school_gradelevels_updated_by_before_insert` BEFORE INSERT ON `school_gradelevels` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `school_gradelevels_updated_by_before_update` BEFORE UPDATE ON `school_gradelevels` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `school_gradelevel_sections`
--

CREATE TABLE `school_gradelevel_sections` (
  `id` int(8) NOT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `name` varchar(50) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `school_gradelevel_sections`
--

INSERT INTO `school_gradelevel_sections` (`id`, `school_id`, `name`, `sort_order`, `last_updated`, `updated_by`) VALUES
(1, 1, 'Section A', 1, '2025-10-24 15:35:18', NULL),
(2, 1, 'Section B', 2, '2025-10-24 15:35:28', NULL),
(3, 1, 'Section C', 3, '2025-10-24 15:35:39', NULL);

--
-- Triggers `school_gradelevel_sections`
--
DELIMITER $$
CREATE TRIGGER `school_gradelevel_sections_updated_by_before_insert` BEFORE INSERT ON `school_gradelevel_sections` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `school_gradelevel_sections_updated_by_before_update` BEFORE UPDATE ON `school_gradelevel_sections` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `school_periods`
--

CREATE TABLE `school_periods` (
  `period_id` int(8) NOT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `title` varchar(100) DEFAULT NULL,
  `short_name` varchar(10) DEFAULT NULL,
  `length` decimal(10,0) DEFAULT NULL,
  `block` varchar(10) DEFAULT NULL,
  `ignore_scheduling` varchar(10) DEFAULT NULL,
  `attendance` varchar(1) DEFAULT NULL,
  `rollover_id` decimal(10,0) DEFAULT NULL,
  `start_time` time NOT NULL,
  `end_time` time NOT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `school_periods`
--

INSERT INTO `school_periods` (`period_id`, `syear`, `school_id`, `sort_order`, `title`, `short_name`, `length`, `block`, `ignore_scheduling`, `attendance`, `rollover_id`, `start_time`, `end_time`, `last_updated`, `updated_by`) VALUES
(1, 2025, 1, 1, 'Daily Attendance', 'Attendance', 15, NULL, NULL, 'Y', NULL, '08:00:00', '08:15:00', '2025-10-24 18:00:00', NULL),
(2, 2025, 1, 2, 'Period 1', 'P1', 50, NULL, NULL, 'Y', NULL, '08:30:00', '09:20:00', '2026-01-23 05:29:41', '1'),
(3, 2025, 1, 3, 'Period 2', 'P2', 50, NULL, NULL, 'Y', NULL, '09:30:00', '10:20:00', '2026-01-23 05:29:41', '1'),
(4, 2025, 1, 4, 'Period 3', 'P3', 50, NULL, NULL, 'Y', NULL, '10:30:00', '11:20:00', '2026-01-23 05:29:42', '1'),
(5, 2025, 1, 5, 'Lunch', 'Lunch', 38, NULL, NULL, 'Y', NULL, '11:21:00', '11:59:00', '2026-01-23 05:29:42', '1'),
(6, 2025, 1, 6, 'Period 4', 'P4', 50, NULL, NULL, 'Y', NULL, '12:00:00', '12:50:00', '2026-01-23 05:29:42', '1'),
(7, 2025, 1, 7, 'Period 5', 'P5', 50, NULL, NULL, 'Y', NULL, '13:00:00', '13:50:00', '2026-01-23 05:29:43', '1'),
(8, 2025, 1, 8, 'Period 6', 'P6', 50, NULL, NULL, 'Y', NULL, '14:00:00', '14:50:00', '2026-01-23 05:29:43', '1');

--
-- Triggers `school_periods`
--
DELIMITER $$
CREATE TRIGGER `school_periods_updated_by_before_insert` BEFORE INSERT ON `school_periods` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `school_periods_updated_by_before_update` BEFORE UPDATE ON `school_periods` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `tu_periods` AFTER UPDATE ON `school_periods` FOR EACH ROW UPDATE course_period_var SET start_time=NEW.start_time,end_time=NEW.end_time WHERE period_id=NEW.period_id
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `school_progress_periods`
--

CREATE TABLE `school_progress_periods` (
  `marking_period_id` int(11) NOT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `quarter_id` decimal(10,0) DEFAULT NULL,
  `title` varchar(50) DEFAULT NULL,
  `short_name` varchar(10) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `start_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL,
  `post_start_date` date DEFAULT NULL,
  `post_end_date` date DEFAULT NULL,
  `does_grades` varchar(1) DEFAULT NULL,
  `does_exam` varchar(1) DEFAULT NULL,
  `does_comments` varchar(1) DEFAULT NULL,
  `rollover_id` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `school_progress_periods`
--
DELIMITER $$
CREATE TRIGGER `school_progress_periods_updated_by_before_insert` BEFORE INSERT ON `school_progress_periods` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `school_progress_periods_updated_by_before_update` BEFORE UPDATE ON `school_progress_periods` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `school_quarters`
--

CREATE TABLE `school_quarters` (
  `marking_period_id` int(11) NOT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `semester_id` decimal(10,0) DEFAULT NULL,
  `title` varchar(50) DEFAULT NULL,
  `short_name` varchar(10) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `start_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL,
  `post_start_date` date DEFAULT NULL,
  `post_end_date` date DEFAULT NULL,
  `does_grades` varchar(1) DEFAULT NULL,
  `does_exam` varchar(1) DEFAULT NULL,
  `does_comments` varchar(1) DEFAULT NULL,
  `rollover_id` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `school_quarters`
--

INSERT INTO `school_quarters` (`marking_period_id`, `syear`, `school_id`, `semester_id`, `title`, `short_name`, `sort_order`, `start_date`, `end_date`, `post_start_date`, `post_end_date`, `does_grades`, `does_exam`, `does_comments`, `rollover_id`, `last_updated`, `updated_by`) VALUES
(14, 2025, 1, 12, 'Quarter 1', 'Q1', 3, '2025-08-04', '2025-10-10', '2025-08-04', '2025-10-10', 'Y', NULL, NULL, NULL, '2025-10-27 11:44:49', NULL),
(15, 2025, 1, 12, 'Quarter 2', 'Q2', 4, '2025-10-13', '2025-12-19', '2025-10-13', '2025-12-19', 'Y', NULL, NULL, NULL, '2025-10-27 11:45:52', NULL),
(16, 2025, 1, 13, 'Quarter 3', 'Q3', 6, '2026-01-05', '2026-03-06', NULL, NULL, NULL, NULL, NULL, NULL, '2025-10-27 11:46:40', NULL),
(17, 2025, 1, 13, 'Quarter 4', 'Q4', 7, '2026-03-16', '2026-05-29', NULL, NULL, NULL, NULL, NULL, NULL, '2025-10-27 11:47:10', NULL);

--
-- Triggers `school_quarters`
--
DELIMITER $$
CREATE TRIGGER `school_quarters_updated_by_before_insert` BEFORE INSERT ON `school_quarters` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `school_quarters_updated_by_before_update` BEFORE UPDATE ON `school_quarters` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `tu_school_quarters` AFTER UPDATE ON `school_quarters` FOR EACH ROW UPDATE course_periods SET begin_date=NEW.start_date,end_date=NEW.end_date WHERE marking_period_id=NEW.marking_period_id
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `school_semesters`
--

CREATE TABLE `school_semesters` (
  `marking_period_id` int(11) NOT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `year_id` decimal(10,0) DEFAULT NULL,
  `title` varchar(50) DEFAULT NULL,
  `short_name` varchar(10) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `start_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL,
  `post_start_date` date DEFAULT NULL,
  `post_end_date` date DEFAULT NULL,
  `does_grades` varchar(1) DEFAULT NULL,
  `does_exam` varchar(1) DEFAULT NULL,
  `does_comments` varchar(1) DEFAULT NULL,
  `rollover_id` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `school_semesters`
--

INSERT INTO `school_semesters` (`marking_period_id`, `syear`, `school_id`, `year_id`, `title`, `short_name`, `sort_order`, `start_date`, `end_date`, `post_start_date`, `post_end_date`, `does_grades`, `does_exam`, `does_comments`, `rollover_id`, `last_updated`, `updated_by`) VALUES
(12, 2025, 1, 1, 'Semester 1', 'SEM1', 2, '2025-08-04', '2025-12-19', NULL, NULL, NULL, NULL, NULL, NULL, '2025-10-25 08:07:11', NULL),
(13, 2025, 1, 1, 'Semester 2', 'SEM2', 3, '2026-01-05', '2026-05-29', NULL, NULL, NULL, NULL, NULL, NULL, '2025-10-25 08:07:43', NULL);

--
-- Triggers `school_semesters`
--
DELIMITER $$
CREATE TRIGGER `school_semesters_updated_by_before_insert` BEFORE INSERT ON `school_semesters` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `school_semesters_updated_by_before_update` BEFORE UPDATE ON `school_semesters` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `tu_school_semesters` AFTER UPDATE ON `school_semesters` FOR EACH ROW UPDATE course_periods SET begin_date=NEW.start_date,end_date=NEW.end_date WHERE marking_period_id=NEW.marking_period_id
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `school_years`
--

CREATE TABLE `school_years` (
  `marking_period_id` int(11) NOT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `title` varchar(50) DEFAULT NULL,
  `short_name` varchar(10) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `start_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL,
  `post_start_date` date DEFAULT NULL,
  `post_end_date` date DEFAULT NULL,
  `does_grades` varchar(1) DEFAULT NULL,
  `does_exam` varchar(1) DEFAULT NULL,
  `does_comments` varchar(1) DEFAULT NULL,
  `rollover_id` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `school_years`
--

INSERT INTO `school_years` (`marking_period_id`, `syear`, `school_id`, `title`, `short_name`, `sort_order`, `start_date`, `end_date`, `post_start_date`, `post_end_date`, `does_grades`, `does_exam`, `does_comments`, `rollover_id`, `last_updated`, `updated_by`) VALUES
(1, 2025, 1, 'Full Year', 'FY', 1, '2025-08-04', '2026-05-29', NULL, NULL, NULL, NULL, NULL, NULL, '2025-10-25 07:54:26', NULL),
(25, 2026, 2, 'Full Year', 'FY', 1, '2026-01-01', '2026-12-31', NULL, NULL, NULL, NULL, NULL, NULL, '2019-07-28 00:26:33', NULL);

--
-- Triggers `school_years`
--
DELIMITER $$
CREATE TRIGGER `school_years_updated_by_before_insert` BEFORE INSERT ON `school_years` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `school_years_updated_by_before_update` BEFORE UPDATE ON `school_years` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `tu_school_years` AFTER UPDATE ON `school_years` FOR EACH ROW UPDATE course_periods SET begin_date=NEW.start_date,end_date=NEW.end_date WHERE marking_period_id=NEW.marking_period_id
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `staff`
--

CREATE TABLE `staff` (
  `staff_id` int(8) NOT NULL,
  `current_school_id` decimal(10,0) DEFAULT NULL,
  `title` varchar(10) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `first_name` varchar(100) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `last_name` varchar(100) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `middle_name` varchar(100) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `phone` varchar(100) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `email` varchar(100) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `profile` varchar(30) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `homeroom` varchar(5) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `profile_id` decimal(10,0) DEFAULT NULL,
  `primary_language_id` int(8) DEFAULT NULL,
  `gender` varchar(8) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `ethnicity_id` int(8) DEFAULT NULL,
  `birthdate` date DEFAULT NULL,
  `alternate_id` varchar(50) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `name_suffix` varchar(32) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `second_language_id` int(8) DEFAULT NULL,
  `third_language_id` int(8) DEFAULT NULL,
  `is_disable` varchar(10) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `physical_disability` varchar(1) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `disability_desc` varchar(225) DEFAULT NULL,
  `img_name` varchar(255) DEFAULT NULL,
  `img_content` longblob DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_unicode_ci;

--
-- Dumping data for table `staff`
--

INSERT INTO `staff` (`staff_id`, `current_school_id`, `title`, `first_name`, `last_name`, `middle_name`, `phone`, `email`, `profile`, `homeroom`, `profile_id`, `primary_language_id`, `gender`, `ethnicity_id`, `birthdate`, `alternate_id`, `name_suffix`, `second_language_id`, `third_language_id`, `is_disable`, `physical_disability`, `disability_desc`, `img_name`, `img_content`, `last_updated`, `updated_by`) VALUES
(1, 1, NULL, 'Himavarshith Reddy', 'Gundam', '', NULL, 'gundamhimavarshith@gmail.com', 'admin', NULL, 0, 1, 'Male', 1, NULL, NULL, NULL, 5, NULL, 'N', 'N', NULL, NULL, NULL, '2026-02-15 12:07:18', '1'),
(2, 1, 'Mrs.', 'Charlotte', 'Davis', NULL, NULL, 'charlotte@gmail.com', NULL, NULL, NULL, 1, 'Female', 1, '1983-02-02', NULL, NULL, NULL, NULL, NULL, 'N', NULL, NULL, NULL, '2025-10-24 18:00:00', NULL),
(3, 1, NULL, 'Tim', 'Jones', NULL, NULL, 'tim@os4ed.com', 'admin', NULL, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'N', NULL, NULL, NULL, '2025-10-24 18:00:00', NULL),
(4, 1, NULL, 'Tim', 'Jones', NULL, NULL, 'timjones@os4ed.com', 'admin', NULL, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'N', NULL, NULL, NULL, '2025-10-24 18:00:00', NULL),
(5, 1, 'Mr.', 'Rudyard', 'Kipling', NULL, NULL, 'kiplling@gmail.com', 'teacher', NULL, 2, 1, 'Male', 1, '1992-09-01', NULL, NULL, NULL, NULL, NULL, 'N', NULL, NULL, NULL, '2026-01-23 05:22:23', '1'),
(6, 1, 'Mr.', 'Charles', 'Dickens', NULL, NULL, 'charles.dickens@os4ed.com', 'teacher', NULL, 2, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'N', NULL, NULL, NULL, '2026-01-23 05:19:58', '1'),
(7, 1, 'Mr.', 'David', 'Hilbert', NULL, NULL, 'david.hilbert@os4ed.com', 'teacher', NULL, 2, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'N', NULL, NULL, NULL, '2026-02-18 08:29:12', '1');

--
-- Triggers `staff`
--
DELIMITER $$
CREATE TRIGGER `staff_updated_by_before_insert` BEFORE INSERT ON `staff` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `staff_updated_by_before_update` BEFORE UPDATE ON `staff` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `staff_address`
--

CREATE TABLE `staff_address` (
  `staff_address_id` int(8) NOT NULL,
  `staff_id` int(8) NOT NULL,
  `staff_address1_primary` text NOT NULL,
  `staff_address2_primary` text DEFAULT NULL,
  `staff_city_primary` varchar(255) NOT NULL,
  `staff_state_primary` varchar(255) NOT NULL,
  `staff_zip_primary` varchar(255) NOT NULL,
  `staff_address1_mail` text NOT NULL,
  `staff_address2_mail` text DEFAULT NULL,
  `staff_city_mail` varchar(255) NOT NULL,
  `staff_state_mail` varchar(255) NOT NULL,
  `staff_zip_mail` varchar(255) NOT NULL,
  `last_update` datetime NOT NULL,
  `staff_pobox_mail` varchar(255) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `staff_address`
--

INSERT INTO `staff_address` (`staff_address_id`, `staff_id`, `staff_address1_primary`, `staff_address2_primary`, `staff_city_primary`, `staff_state_primary`, `staff_zip_primary`, `staff_address1_mail`, `staff_address2_mail`, `staff_city_mail`, `staff_state_mail`, `staff_zip_mail`, `last_update`, `staff_pobox_mail`, `last_updated`, `updated_by`) VALUES
(1, 5, '123 Main st.', 'Secaucus', 'Atlanta', 'Georgia', '12345', '123 Main st.', 'Secaucus', 'Atlanta', 'Georgia', '12345', '0000-00-00 00:00:00', NULL, '2025-10-24 18:00:00', NULL);

--
-- Triggers `staff_address`
--
DELIMITER $$
CREATE TRIGGER `staff_address_updated_by_before_insert` BEFORE INSERT ON `staff_address` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `staff_address_updated_by_before_update` BEFORE UPDATE ON `staff_address` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `staff_certification`
--

CREATE TABLE `staff_certification` (
  `staff_certification_id` int(8) NOT NULL,
  `staff_id` int(8) NOT NULL,
  `staff_certification_date` date DEFAULT NULL,
  `staff_certification_expiry_date` date DEFAULT NULL,
  `staff_certification_code` varchar(127) DEFAULT NULL,
  `staff_certification_short_name` varchar(127) DEFAULT NULL,
  `staff_certification_name` varchar(255) DEFAULT NULL,
  `staff_primary_certification_indicator` char(1) DEFAULT NULL,
  `last_update` datetime DEFAULT NULL,
  `staff_certification_description` text DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `staff_certification`
--
DELIMITER $$
CREATE TRIGGER `staff_certification_updated_by_before_insert` BEFORE INSERT ON `staff_certification` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `staff_certification_updated_by_before_update` BEFORE UPDATE ON `staff_certification` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `staff_contact`
--

CREATE TABLE `staff_contact` (
  `staff_phone_id` int(8) NOT NULL,
  `staff_id` int(8) NOT NULL,
  `last_update` datetime NOT NULL,
  `staff_home_phone` varchar(62) DEFAULT NULL,
  `staff_mobile_phone` varchar(62) DEFAULT NULL,
  `staff_work_phone` varchar(62) DEFAULT NULL,
  `staff_work_email` varchar(127) DEFAULT NULL,
  `staff_personal_email` varchar(127) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `staff_contact`
--

INSERT INTO `staff_contact` (`staff_phone_id`, `staff_id`, `last_update`, `staff_home_phone`, `staff_mobile_phone`, `staff_work_phone`, `staff_work_email`, `staff_personal_email`, `last_updated`, `updated_by`) VALUES
(1, 5, '0000-00-00 00:00:00', '3179138170', NULL, NULL, NULL, NULL, '2025-10-24 18:00:00', NULL);

--
-- Triggers `staff_contact`
--
DELIMITER $$
CREATE TRIGGER `staff_contact_updated_by_before_insert` BEFORE INSERT ON `staff_contact` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `staff_contact_updated_by_before_update` BEFORE UPDATE ON `staff_contact` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `staff_emergency_contact`
--

CREATE TABLE `staff_emergency_contact` (
  `staff_emergency_contact_id` int(8) NOT NULL,
  `staff_id` int(8) NOT NULL,
  `staff_emergency_first_name` varchar(255) NOT NULL,
  `staff_emergency_last_name` varchar(255) NOT NULL,
  `staff_emergency_relationship` varchar(255) NOT NULL,
  `staff_emergency_home_phone` varchar(64) DEFAULT NULL,
  `staff_emergency_mobile_phone` varchar(64) DEFAULT NULL,
  `staff_emergency_work_phone` varchar(64) DEFAULT NULL,
  `staff_emergency_email` varchar(255) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `staff_emergency_contact`
--

INSERT INTO `staff_emergency_contact` (`staff_emergency_contact_id`, `staff_id`, `staff_emergency_first_name`, `staff_emergency_last_name`, `staff_emergency_relationship`, `staff_emergency_home_phone`, `staff_emergency_mobile_phone`, `staff_emergency_work_phone`, `staff_emergency_email`, `last_updated`, `updated_by`) VALUES
(1, 5, 'Poulami', 'Bose', '', NULL, NULL, NULL, NULL, '2025-12-30 11:35:47', NULL);

--
-- Triggers `staff_emergency_contact`
--
DELIMITER $$
CREATE TRIGGER `staff_emergency_contact_updated_by_before_insert` BEFORE INSERT ON `staff_emergency_contact` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `staff_emergency_contact_updated_by_before_update` BEFORE UPDATE ON `staff_emergency_contact` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `staff_fields`
--

CREATE TABLE `staff_fields` (
  `id` int(8) NOT NULL,
  `type` varchar(10) DEFAULT NULL,
  `search` varchar(1) DEFAULT NULL,
  `title` varchar(30) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `select_options` varchar(10000) DEFAULT NULL,
  `category_id` decimal(10,0) DEFAULT NULL,
  `system_field` char(1) DEFAULT NULL,
  `required` varchar(1) DEFAULT NULL,
  `default_selection` varchar(255) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `staff_fields`
--
DELIMITER $$
CREATE TRIGGER `staff_fields_updated_by_before_insert` BEFORE INSERT ON `staff_fields` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `staff_fields_updated_by_before_update` BEFORE UPDATE ON `staff_fields` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `staff_field_categories`
--

CREATE TABLE `staff_field_categories` (
  `id` int(8) NOT NULL,
  `title` varchar(100) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `include` varchar(100) DEFAULT NULL,
  `admin` char(1) DEFAULT NULL,
  `teacher` char(1) DEFAULT NULL,
  `parent` char(1) DEFAULT NULL,
  `none` char(1) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `staff_field_categories`
--

INSERT INTO `staff_field_categories` (`id`, `title`, `sort_order`, `include`, `admin`, `teacher`, `parent`, `none`, `last_updated`, `updated_by`) VALUES
(1, 'Demographic Info', 1, NULL, 'Y', 'Y', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(2, 'Addresses & Contacts', 2, NULL, 'Y', 'Y', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(3, 'School Information', 3, NULL, 'Y', 'Y', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(4, 'Certification Information', 4, NULL, 'Y', 'Y', 'Y', 'Y', '2019-07-28 19:26:33', NULL),
(5, 'Schedule', 5, NULL, 'Y', 'Y', NULL, NULL, '2019-07-28 19:26:33', NULL),
(6, 'Files', 6, NULL, 'Y', 'Y', NULL, NULL, '2019-07-28 23:26:33', NULL);

--
-- Triggers `staff_field_categories`
--
DELIMITER $$
CREATE TRIGGER `staff_field_categories_updated_by_before_insert` BEFORE INSERT ON `staff_field_categories` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `staff_field_categories_updated_by_before_update` BEFORE UPDATE ON `staff_field_categories` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `staff_school_info`
--

CREATE TABLE `staff_school_info` (
  `staff_school_info_id` int(8) NOT NULL,
  `staff_id` int(8) NOT NULL,
  `category` varchar(255) NOT NULL,
  `job_title` varchar(255) DEFAULT NULL,
  `joining_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL,
  `home_school` int(8) NOT NULL,
  `opensis_access` char(1) NOT NULL DEFAULT 'N',
  `opensis_profile` varchar(255) DEFAULT NULL,
  `school_access` varchar(255) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `staff_school_info`
--

INSERT INTO `staff_school_info` (`staff_school_info_id`, `staff_id`, `category`, `job_title`, `joining_date`, `end_date`, `home_school`, `opensis_access`, `opensis_profile`, `school_access`, `last_updated`, `updated_by`) VALUES
(1, 1, 'Super Administrator', 'Super Administrator', '2019-01-01', NULL, 1, 'Y', '0', '1', '2020-01-22 16:18:03', NULL),
(2, 2, 'Administrator', NULL, '2025-08-04', NULL, 1, 'N', NULL, ',,', '2025-10-07 18:58:29', NULL),
(3, 3, 'Administrator', 'Administrator', '2025-08-04', NULL, 1, 'Y', '0', ',1,', '2025-12-05 21:31:46', NULL),
(4, 4, 'Administrator', 'Administrator', '2025-08-04', NULL, 1, 'Y', '0', ',1,', '2025-12-05 22:58:16', NULL),
(5, 5, 'Teacher', 'Teacher', '2025-08-04', NULL, 1, 'Y', '2', ',1,', '2026-01-23 05:22:22', '1'),
(6, 6, 'Teacher', 'Teacher', '2025-08-04', NULL, 1, 'Y', '2', ',1,', '2026-01-23 05:19:58', '1'),
(7, 7, 'Teacher', 'Teacher', '2025-08-04', NULL, 1, 'Y', '2', ',1,', '2025-12-30 18:05:36', NULL);

--
-- Triggers `staff_school_info`
--
DELIMITER $$
CREATE TRIGGER `staff_school_info_updated_by_before_insert` BEFORE INSERT ON `staff_school_info` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `staff_school_info_updated_by_before_update` BEFORE UPDATE ON `staff_school_info` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `staff_school_relationship`
--

CREATE TABLE `staff_school_relationship` (
  `staff_id` int(11) NOT NULL,
  `school_id` int(11) NOT NULL,
  `syear` int(4) NOT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL,
  `start_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `staff_school_relationship`
--

INSERT INTO `staff_school_relationship` (`staff_id`, `school_id`, `syear`, `last_updated`, `updated_by`, `start_date`, `end_date`) VALUES
(1, 1, 2025, '2025-10-25 07:54:26', NULL, '2025-08-04', '0000-00-00'),
(1, 2, 2026, '2022-08-04 17:15:19', NULL, '0000-00-00', '0000-00-00'),
(2, 1, 2025, '2025-12-22 00:41:13', NULL, '2025-08-04', NULL),
(3, 1, 2025, '2025-12-22 00:41:13', NULL, '2025-08-04', NULL),
(4, 1, 2025, '2025-12-22 00:41:13', NULL, '2025-08-04', NULL),
(5, 1, 2025, '2026-01-23 05:22:22', '1', '2025-08-04', NULL),
(6, 1, 2025, '2026-01-23 05:19:58', '1', '2025-08-04', NULL),
(7, 1, 2025, '2025-12-22 00:41:13', NULL, '2025-08-04', NULL),
(9, 1, 2025, '2026-02-27 09:13:02', NULL, NULL, NULL);

--
-- Triggers `staff_school_relationship`
--
DELIMITER $$
CREATE TRIGGER `staff_school_relationship_updated_by_before_insert` BEFORE INSERT ON `staff_school_relationship` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `staff_school_relationship_updated_by_before_update` BEFORE UPDATE ON `staff_school_relationship` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `students`
--

CREATE TABLE `students` (
  `student_id` int(8) NOT NULL,
  `last_name` varchar(50) NOT NULL,
  `first_name` varchar(50) NOT NULL,
  `middle_name` varchar(50) DEFAULT NULL,
  `name_suffix` varchar(3) DEFAULT NULL,
  `gender` varchar(255) DEFAULT NULL,
  `ethnicity_id` int(11) DEFAULT NULL,
  `common_name` varchar(255) DEFAULT NULL,
  `social_security` varchar(255) DEFAULT NULL,
  `birthdate` varchar(255) DEFAULT NULL,
  `language_id` int(8) DEFAULT NULL,
  `estimated_grad_date` varchar(255) DEFAULT NULL,
  `alt_id` varchar(50) DEFAULT NULL,
  `email` varchar(50) DEFAULT NULL,
  `phone` varchar(30) DEFAULT NULL,
  `is_disable` varchar(10) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `students`
--

INSERT INTO `students` (`student_id`, `last_name`, `first_name`, `middle_name`, `name_suffix`, `gender`, `ethnicity_id`, `common_name`, `social_security`, `birthdate`, `language_id`, `estimated_grad_date`, `alt_id`, `email`, `phone`, `is_disable`, `last_updated`, `updated_by`) VALUES
(1, 'Ahuja', 'Vihaan', NULL, NULL, 'Male', 3, NULL, NULL, '1993-06-02', 1, NULL, NULL, NULL, NULL, NULL, '2025-10-07 13:51:27', NULL),
(2, 'Boucher', 'Arthur', NULL, NULL, 'Male', 1, NULL, NULL, '2005-08-24', 5, NULL, NULL, NULL, NULL, NULL, '2025-10-07 13:53:12', NULL),
(3, 'Brown', 'Sophia', NULL, NULL, 'Female', 1, NULL, NULL, '2005-10-04', 1, NULL, NULL, NULL, NULL, NULL, '2025-10-07 13:56:34', NULL),
(4, 'Fang', 'Wang', NULL, NULL, 'Female', 6, NULL, NULL, '2004-01-08', 4, NULL, NULL, NULL, NULL, NULL, '2025-10-07 14:29:55', NULL),
(5, 'Garcia', 'Clare', NULL, NULL, 'Female', 1, NULL, NULL, '2005-05-10', NULL, NULL, NULL, NULL, NULL, NULL, '2025-10-07 15:21:24', NULL),
(6, 'Jones', 'Amelia', NULL, NULL, 'Female', 4, NULL, NULL, '1992-06-09', 1, NULL, NULL, NULL, NULL, NULL, '2025-10-07 15:22:15', NULL),
(7, 'Keita', 'Audre', NULL, NULL, 'Female', 5, NULL, NULL, '2002-01-01', 1, NULL, NULL, NULL, NULL, NULL, '2025-10-07 15:23:15', NULL),
(8, 'Kimathi', 'Kwame', NULL, NULL, 'Male', 8, NULL, NULL, '2006-05-01', 1, NULL, NULL, NULL, NULL, NULL, '2025-10-07 15:29:04', NULL),
(9, 'Miller', 'James', NULL, NULL, 'Male', 1, NULL, NULL, '2005-05-11', 14, NULL, NULL, NULL, NULL, NULL, '2025-10-07 15:35:02', NULL),
(10, 'Sharma', 'Aarohi', NULL, NULL, 'Female', 7, NULL, NULL, '1993-02-16', 3, NULL, NULL, NULL, NULL, NULL, '2025-10-07 15:39:28', NULL),
(11, 'Silva', 'Luis', NULL, NULL, 'Male', 9, NULL, NULL, '2005-03-17', 13, NULL, NULL, NULL, NULL, NULL, '2025-10-07 15:40:43', NULL),
(12, 'Smith', 'Oliver', NULL, NULL, 'Male', 5, NULL, NULL, '1992-02-04', 11, NULL, NULL, NULL, NULL, NULL, '2025-10-07 15:41:40', NULL),
(13, 'Watanabe', 'Akari', NULL, NULL, 'Female', 6, NULL, NULL, '2005-05-03', 10, NULL, NULL, NULL, NULL, NULL, '2025-10-07 15:42:33', NULL),
(14, 'Wei', 'Li', NULL, NULL, 'Male', 8, NULL, NULL, '2004-02-11', 4, NULL, NULL, NULL, NULL, NULL, '2025-10-07 15:43:24', NULL),
(15, 'Yamamoto', 'Akio', NULL, NULL, 'Male', 10, NULL, NULL, '2005-06-01', 15, NULL, NULL, NULL, NULL, NULL, '2025-10-07 15:44:20', NULL),
(16, 'Student', 'AutoTest1772102580055', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-26 10:43:00', NULL),
(17, 'Student', 'AutoTest1772103086582', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-26 10:51:26', NULL),
(18, 'Student', 'AutoTest1772103293029', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-26 10:54:53', NULL),
(19, 'Student', 'AutoTest1772103954615', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-26 11:05:54', NULL),
(20, 'Smith', 'Sarah', '', NULL, NULL, NULL, NULL, NULL, '2015-03-15', NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-27 06:36:34', NULL),
(21, 'Student', 'AutoTest1772183660430', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-27 09:14:20', NULL),
(22, 'Student', 'AutoTest1772186109853', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-27 09:55:09', NULL),
(23, 'Student', 'AutoTest1772190310812', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-27 11:05:10', NULL),
(24, 'Student', 'AutoTest1772190973279', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-27 11:16:13', NULL),
(25, 'Student', 'AutoTest1772191412781', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-27 11:23:32', NULL),
(26, 'Student', 'AutoTest1772192054965', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-27 11:34:14', NULL),
(27, 'Student', 'AutoTest1772212501838', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-27 17:15:01', NULL),
(28, 'Student', 'AutoTest1772213375972', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-27 17:29:35', NULL),
(29, 'Student', 'AutoTest1772213959769', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-27 17:39:19', NULL),
(30, 'Student', 'AutoTest1772214985186', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-27 17:56:25', NULL),
(31, 'Student', 'AutoTest1772215338989', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-27 18:02:18', NULL),
(32, 'Student', 'AutoTest1772259225171', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-28 06:13:45', NULL),
(33, 'Student', 'AutoTest1772260172626', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-28 06:29:32', NULL),
(34, 'Student', 'AutoTest1772260598196', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-28 06:36:38', NULL),
(35, 'Student', 'AutoTest1772270171865', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-28 09:16:11', NULL),
(36, 'Student', 'AutoTest1772273311266', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-28 10:08:31', NULL),
(37, 'Student', 'AutoTest1772275777452', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-28 10:49:37', NULL),
(38, 'Student', 'AutoTest1772287310737', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-02-28 14:01:50', NULL),
(39, 'Student', 'AutoTest1772852819631', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-03-07 03:06:59', NULL);

--
-- Triggers `students`
--
DELIMITER $$
CREATE TRIGGER `students_updated_by_before_insert` BEFORE INSERT ON `students` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `students_updated_by_before_update` BEFORE UPDATE ON `students` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `students_join_people`
--

CREATE TABLE `students_join_people` (
  `id` int(8) NOT NULL,
  `student_id` decimal(10,0) NOT NULL,
  `person_id` decimal(10,0) NOT NULL,
  `is_emergency` varchar(10) DEFAULT NULL,
  `emergency_type` varchar(100) DEFAULT NULL,
  `relationship` varchar(100) NOT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `students_join_people`
--
DELIMITER $$
CREATE TRIGGER `students_join_people_updated_by_before_insert` BEFORE INSERT ON `students_join_people` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `students_join_people_updated_by_before_update` BEFORE UPDATE ON `students_join_people` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `student_address`
--

CREATE TABLE `student_address` (
  `id` int(11) NOT NULL,
  `student_id` int(11) NOT NULL,
  `syear` int(11) NOT NULL,
  `school_id` int(11) NOT NULL,
  `street_address_1` varchar(5000) DEFAULT NULL,
  `street_address_2` varchar(5000) DEFAULT NULL,
  `city` varchar(255) DEFAULT NULL,
  `state` varchar(255) DEFAULT NULL,
  `zipcode` varchar(255) DEFAULT NULL,
  `bus_pickup` varchar(1) DEFAULT NULL,
  `bus_dropoff` varchar(1) DEFAULT NULL,
  `bus_no` varchar(255) DEFAULT NULL,
  `type` varchar(500) NOT NULL,
  `people_id` int(11) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `student_address`
--
DELIMITER $$
CREATE TRIGGER `student_address_updated_by_before_insert` BEFORE INSERT ON `student_address` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `student_address_updated_by_before_update` BEFORE UPDATE ON `student_address` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `student_eligibility_activities`
--

CREATE TABLE `student_eligibility_activities` (
  `syear` decimal(4,0) DEFAULT NULL,
  `student_id` decimal(10,0) DEFAULT NULL,
  `activity_id` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `student_eligibility_activities`
--
DELIMITER $$
CREATE TRIGGER `student_eligibility_activities_updated_by_before_insert` BEFORE INSERT ON `student_eligibility_activities` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `student_eligibility_activities_updated_by_before_update` BEFORE UPDATE ON `student_eligibility_activities` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `student_enrollment`
--

CREATE TABLE `student_enrollment` (
  `id` int(8) NOT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `student_id` decimal(10,0) DEFAULT NULL,
  `grade_id` decimal(10,0) DEFAULT NULL,
  `section_id` varchar(255) DEFAULT NULL,
  `start_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL,
  `enrollment_code` decimal(10,0) DEFAULT NULL,
  `drop_code` decimal(10,0) DEFAULT NULL,
  `next_school` decimal(10,0) DEFAULT NULL,
  `calendar_id` decimal(10,0) DEFAULT NULL,
  `last_school` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `student_enrollment`
--

INSERT INTO `student_enrollment` (`id`, `syear`, `school_id`, `student_id`, `grade_id`, `section_id`, `start_date`, `end_date`, `enrollment_code`, `drop_code`, `next_school`, `calendar_id`, `last_school`, `last_updated`, `updated_by`) VALUES
(1, 2025, 1, 1, 3, NULL, '2025-08-04', NULL, 5, NULL, 1, 1, NULL, '2025-12-22 00:41:21', NULL),
(2, 2025, 1, 2, 2, NULL, '2025-08-04', NULL, 5, NULL, 1, 1, NULL, '2025-12-22 00:41:21', NULL),
(3, 2025, 1, 3, 2, NULL, '2025-08-04', NULL, 5, NULL, 1, 1, NULL, '2025-12-22 00:41:21', NULL),
(4, 2025, 1, 4, 2, NULL, '2025-08-04', NULL, 5, NULL, 1, 1, NULL, '2025-12-22 00:41:21', NULL),
(5, 2025, 1, 5, 2, NULL, '2025-08-04', NULL, 5, NULL, 1, 1, NULL, '2025-12-22 00:41:21', NULL),
(6, 2025, 1, 6, 2, NULL, '2025-08-04', NULL, 5, NULL, 1, 1, NULL, '2025-12-22 00:41:21', NULL),
(7, 2025, 1, 7, 4, NULL, '2025-08-04', NULL, 5, NULL, -1, 1, NULL, '2025-12-22 14:11:26', NULL),
(8, 2025, 1, 8, 4, NULL, '2025-08-04', NULL, 5, NULL, -1, 1, NULL, '2025-12-22 14:11:26', NULL),
(9, 2025, 1, 9, 2, NULL, '2025-08-04', NULL, 5, NULL, 1, 1, NULL, '2025-12-22 00:41:21', NULL),
(10, 2025, 1, 10, 3, NULL, '2025-08-04', NULL, 5, NULL, 1, 1, NULL, '2025-12-22 00:41:21', NULL),
(11, 2025, 1, 11, 1, NULL, '2025-08-04', NULL, 5, NULL, 1, 1, NULL, '2025-12-22 00:41:21', NULL),
(12, 2025, 1, 12, 3, NULL, '2025-08-04', NULL, 5, NULL, 1, 1, NULL, '2025-12-22 00:41:21', NULL),
(13, 2025, 1, 13, 4, NULL, '2025-08-04', NULL, 5, NULL, -1, 1, NULL, '2025-12-22 14:11:26', NULL),
(14, 2025, 1, 14, 2, NULL, '2025-08-04', NULL, 5, NULL, 1, 1, NULL, '2025-12-22 00:41:21', NULL),
(15, 2025, 1, 15, 3, NULL, '2025-08-04', NULL, 5, NULL, 1, 1, NULL, '2025-12-22 00:41:21', NULL),
(16, 2025, 1, 16, 5, NULL, '2026-02-26', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-26 10:43:00', NULL),
(17, 2025, 1, 17, 5, NULL, '2026-02-26', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-26 10:51:26', NULL),
(18, 2025, 1, 18, 5, NULL, '2026-02-26', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-26 10:54:53', NULL),
(19, 2025, 1, 19, 5, NULL, '2026-02-26', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-26 11:05:54', NULL),
(20, 2025, 1, 20, NULL, NULL, '2026-02-27', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-27 06:36:34', NULL),
(21, 2025, 1, 21, 5, NULL, '2026-02-27', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-27 09:14:20', NULL),
(22, 2025, 1, 22, 5, NULL, '2026-02-27', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-27 09:55:09', NULL),
(23, 2025, 1, 23, 5, NULL, '2026-02-27', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-27 11:05:10', NULL),
(24, 2025, 1, 24, 5, NULL, '2026-02-27', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-27 11:16:13', NULL),
(25, 2025, 1, 25, 5, NULL, '2026-02-27', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-27 11:23:32', NULL),
(26, 2025, 1, 26, 5, NULL, '2026-02-27', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-27 11:34:14', NULL),
(27, 2025, 1, 27, 5, NULL, '2026-02-27', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-27 17:15:01', NULL),
(28, 2025, 1, 28, 5, NULL, '2026-02-27', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-27 17:29:35', NULL),
(29, 2025, 1, 29, 5, NULL, '2026-02-27', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-27 17:39:19', NULL),
(30, 2025, 1, 30, 5, NULL, '2026-02-27', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-27 17:56:25', NULL),
(31, 2025, 1, 31, 5, NULL, '2026-02-27', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-27 18:02:19', NULL),
(32, 2025, 1, 32, 5, NULL, '2026-02-28', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-28 06:13:45', NULL),
(33, 2025, 1, 33, 5, NULL, '2026-02-28', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-28 06:29:32', NULL),
(34, 2025, 1, 34, 5, NULL, '2026-02-28', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-28 06:36:38', NULL),
(35, 2025, 1, 35, 5, NULL, '2026-02-28', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-28 09:16:11', NULL),
(36, 2025, 1, 36, 5, NULL, '2026-02-28', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-28 10:08:31', NULL),
(37, 2025, 1, 37, 5, NULL, '2026-02-28', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-28 10:49:37', NULL),
(38, 2025, 1, 38, 5, NULL, '2026-02-28', NULL, 0, NULL, NULL, NULL, NULL, '2026-02-28 14:01:50', NULL),
(39, 2025, 1, 39, 5, NULL, '2026-03-07', NULL, 0, NULL, NULL, NULL, NULL, '2026-03-07 03:06:59', NULL);

--
-- Triggers `student_enrollment`
--
DELIMITER $$
CREATE TRIGGER `student_enrollment_updated_by_before_insert` BEFORE INSERT ON `student_enrollment` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `student_enrollment_updated_by_before_update` BEFORE UPDATE ON `student_enrollment` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `student_enrollment_codes`
--

CREATE TABLE `student_enrollment_codes` (
  `id` int(8) NOT NULL,
  `syear` decimal(4,0) DEFAULT NULL,
  `title` varchar(100) DEFAULT NULL,
  `short_name` varchar(10) DEFAULT NULL,
  `type` varchar(4) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `student_enrollment_codes`
--

INSERT INTO `student_enrollment_codes` (`id`, `syear`, `title`, `short_name`, `type`, `last_updated`, `updated_by`) VALUES
(1, 2025, 'Transferred Out', 'TRAN', 'TrnD', '2019-07-28 12:56:33', NULL),
(2, 2025, 'Transferred In', 'TRAN', 'TrnE', '2019-07-28 12:56:33', NULL),
(3, 2025, 'Rolled Over', 'ROLL', 'Roll', '2019-07-28 12:56:33', NULL),
(4, 2025, 'Dropped Out', 'DROP', 'Drop', '2019-07-28 12:56:33', NULL),
(5, 2025, 'New', 'NEW', 'Add', '2019-07-28 12:56:33', NULL);

--
-- Triggers `student_enrollment_codes`
--
DELIMITER $$
CREATE TRIGGER `student_enrollment_codes_updated_by_before_insert` BEFORE INSERT ON `student_enrollment_codes` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `student_enrollment_codes_updated_by_before_update` BEFORE UPDATE ON `student_enrollment_codes` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `student_field_categories`
--

CREATE TABLE `student_field_categories` (
  `id` int(8) NOT NULL,
  `title` varchar(100) DEFAULT NULL,
  `sort_order` decimal(10,0) DEFAULT NULL,
  `include` varchar(100) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `student_field_categories`
--

INSERT INTO `student_field_categories` (`id`, `title`, `sort_order`, `include`, `last_updated`, `updated_by`) VALUES
(1, 'General Info', 1, NULL, '2019-07-28 19:26:33', NULL),
(2, 'Medical', 3, NULL, '2019-07-28 19:26:33', NULL),
(3, 'Addresses & Contacts', 2, NULL, '2019-07-28 19:26:33', NULL),
(4, 'Comments', 4, NULL, '2019-07-28 19:26:33', NULL),
(5, 'Goals', 5, NULL, '2019-07-28 19:26:33', NULL),
(6, 'Enrollment Info', 6, NULL, '2019-07-28 19:26:33', NULL),
(7, 'Files', 7, NULL, '2019-07-28 19:26:33', NULL);

--
-- Triggers `student_field_categories`
--
DELIMITER $$
CREATE TRIGGER `student_field_categories_updated_by_before_insert` BEFORE INSERT ON `student_field_categories` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `student_field_categories_updated_by_before_update` BEFORE UPDATE ON `student_field_categories` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `student_goal`
--

CREATE TABLE `student_goal` (
  `goal_id` int(8) NOT NULL,
  `student_id` decimal(10,0) NOT NULL,
  `goal_title` varchar(100) DEFAULT NULL,
  `start_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL,
  `goal_description` text DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `syear` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `student_goal`
--
DELIMITER $$
CREATE TRIGGER `student_goal_updated_by_before_insert` BEFORE INSERT ON `student_goal` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `student_goal_updated_by_before_update` BEFORE UPDATE ON `student_goal` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `student_goal_progress`
--

CREATE TABLE `student_goal_progress` (
  `progress_id` int(8) NOT NULL,
  `goal_id` decimal(10,0) NOT NULL,
  `student_id` decimal(10,0) NOT NULL,
  `start_date` date DEFAULT NULL,
  `progress_name` text NOT NULL,
  `proficiency` varchar(100) NOT NULL,
  `progress_description` text NOT NULL,
  `course_period_id` decimal(10,0) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `student_goal_progress`
--
DELIMITER $$
CREATE TRIGGER `student_goal_progress_updated_by_before_insert` BEFORE INSERT ON `student_goal_progress` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `student_goal_progress_updated_by_before_update` BEFORE UPDATE ON `student_goal_progress` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `student_gpa_calculated`
--

CREATE TABLE `student_gpa_calculated` (
  `student_id` decimal(10,0) DEFAULT NULL,
  `marking_period_id` int(11) DEFAULT NULL,
  `mp` varchar(4) DEFAULT NULL,
  `gpa` decimal(10,2) DEFAULT NULL,
  `weighted_gpa` decimal(10,2) DEFAULT NULL,
  `unweighted_gpa` decimal(10,2) DEFAULT NULL,
  `class_rank` decimal(10,0) DEFAULT NULL,
  `grade_level_short` varchar(100) DEFAULT NULL,
  `cgpa` decimal(10,2) DEFAULT NULL,
  `cum_unweighted_factor` decimal(10,6) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `student_gpa_calculated`
--

INSERT INTO `student_gpa_calculated` (`student_id`, `marking_period_id`, `mp`, `gpa`, `weighted_gpa`, `unweighted_gpa`, `class_rank`, `grade_level_short`, `cgpa`, `cum_unweighted_factor`, `last_updated`, `updated_by`) VALUES
(1, 12, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0.750000, '2025-10-27 08:53:57', NULL),
(2, 12, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2025-10-27 08:32:29', NULL),
(3, 12, NULL, 3.00, NULL, 3.00, 1, NULL, NULL, NULL, '2025-10-27 08:54:04', NULL),
(7, 12, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2025-10-27 08:53:24', NULL);

--
-- Triggers `student_gpa_calculated`
--
DELIMITER $$
CREATE TRIGGER `student_gpa_calculated_updated_by_before_insert` BEFORE INSERT ON `student_gpa_calculated` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `student_gpa_calculated_updated_by_before_update` BEFORE UPDATE ON `student_gpa_calculated` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `student_immunization`
--

CREATE TABLE `student_immunization` (
  `id` int(8) NOT NULL,
  `student_id` decimal(10,0) DEFAULT NULL,
  `type` varchar(25) DEFAULT NULL,
  `medical_date` date DEFAULT NULL,
  `comments` longtext DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `student_immunization`
--
DELIMITER $$
CREATE TRIGGER `student_immunization_updated_by_before_insert` BEFORE INSERT ON `student_immunization` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `student_immunization_updated_by_before_update` BEFORE UPDATE ON `student_immunization` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `student_medical_alerts`
--

CREATE TABLE `student_medical_alerts` (
  `id` int(8) NOT NULL,
  `student_id` decimal(10,0) DEFAULT NULL,
  `title` text DEFAULT NULL,
  `alert_date` date DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `student_medical_alerts`
--
DELIMITER $$
CREATE TRIGGER `student_medical_alerts_updated_by_before_insert` BEFORE INSERT ON `student_medical_alerts` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `student_medical_alerts_updated_by_before_update` BEFORE UPDATE ON `student_medical_alerts` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `student_medical_notes`
--

CREATE TABLE `student_medical_notes` (
  `id` int(8) NOT NULL,
  `student_id` decimal(10,0) NOT NULL,
  `doctors_note_date` date DEFAULT NULL,
  `doctors_note_comments` longtext DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `student_medical_notes`
--

INSERT INTO `student_medical_notes` (`id`, `student_id`, `doctors_note_date`, `doctors_note_comments`, `last_updated`, `updated_by`) VALUES
(1, 13, '2025-08-10', 'Arthur is allergic to prawns/ crabs. He has recorded medical history of allergic symptoms.  ', '2025-08-10 16:31:28', NULL);

--
-- Triggers `student_medical_notes`
--
DELIMITER $$
CREATE TRIGGER `student_medical_notes_updated_by_before_insert` BEFORE INSERT ON `student_medical_notes` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `student_medical_notes_updated_by_before_update` BEFORE UPDATE ON `student_medical_notes` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `student_medical_visits`
--

CREATE TABLE `student_medical_visits` (
  `id` int(8) NOT NULL,
  `student_id` decimal(10,0) DEFAULT NULL,
  `school_date` date DEFAULT NULL,
  `time_in` varchar(20) DEFAULT NULL,
  `time_out` varchar(20) DEFAULT NULL,
  `reason` text DEFAULT NULL,
  `result` text DEFAULT NULL,
  `comments` longtext DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `student_medical_visits`
--

INSERT INTO `student_medical_visits` (`id`, `student_id`, `school_date`, `time_in`, `time_out`, `reason`, `result`, `comments`, `last_updated`, `updated_by`) VALUES
(1, 13, '2025-08-10', '10:00AM', '10:30AM', 'Rashes on skin', 'Treatment given', NULL, '2025-08-10 16:31:28', NULL);

--
-- Triggers `student_medical_visits`
--
DELIMITER $$
CREATE TRIGGER `student_medical_visits_updated_by_before_insert` BEFORE INSERT ON `student_medical_visits` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `student_medical_visits_updated_by_before_update` BEFORE UPDATE ON `student_medical_visits` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `student_mp_comments`
--

CREATE TABLE `student_mp_comments` (
  `id` int(8) NOT NULL,
  `student_id` decimal(10,0) NOT NULL,
  `syear` decimal(4,0) NOT NULL,
  `marking_period_id` int(11) NOT NULL,
  `staff_id` int(11) DEFAULT NULL,
  `comment` longtext DEFAULT NULL,
  `comment_date` date DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `student_mp_comments`
--

INSERT INTO `student_mp_comments` (`id`, `student_id`, `syear`, `marking_period_id`, `staff_id`, `comment`, `comment_date`, `last_updated`, `updated_by`) VALUES
(1, 13, 2025, 14, 1, 'Arthur is doing well in his assignments. ', '2025-08-12', '2025-08-12 16:32:22', NULL);

--
-- Triggers `student_mp_comments`
--
DELIMITER $$
CREATE TRIGGER `student_mp_comments_updated_by_before_insert` BEFORE INSERT ON `student_mp_comments` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `student_mp_comments_updated_by_before_update` BEFORE UPDATE ON `student_mp_comments` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `student_report_card_comments`
--

CREATE TABLE `student_report_card_comments` (
  `syear` decimal(4,0) NOT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `student_id` decimal(10,0) NOT NULL,
  `course_period_id` decimal(10,0) NOT NULL,
  `report_card_comment_id` decimal(10,0) NOT NULL,
  `comment` varchar(1) DEFAULT NULL,
  `marking_period_id` int(11) NOT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `student_report_card_comments`
--
DELIMITER $$
CREATE TRIGGER `student_report_card_comments_updated_by_before_insert` BEFORE INSERT ON `student_report_card_comments` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `student_report_card_comments_updated_by_before_update` BEFORE UPDATE ON `student_report_card_comments` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `student_report_card_grades`
--

CREATE TABLE `student_report_card_grades` (
  `syear` decimal(4,0) DEFAULT NULL,
  `school_id` decimal(10,0) DEFAULT NULL,
  `student_id` decimal(10,0) NOT NULL,
  `course_period_id` decimal(10,0) DEFAULT NULL,
  `report_card_grade_id` decimal(10,0) DEFAULT NULL,
  `report_card_comment_id` decimal(10,0) DEFAULT NULL,
  `comment` longtext DEFAULT NULL,
  `grade_percent` decimal(5,2) DEFAULT NULL,
  `marking_period_id` varchar(10) NOT NULL,
  `grade_letter` varchar(5) DEFAULT NULL,
  `weighted_gp` decimal(10,3) DEFAULT NULL,
  `unweighted_gp` decimal(10,3) DEFAULT NULL,
  `gp_scale` decimal(10,3) DEFAULT NULL,
  `gpa_cal` varchar(2) DEFAULT NULL,
  `credit_attempted` decimal(10,3) DEFAULT NULL,
  `credit_earned` decimal(10,3) DEFAULT NULL,
  `credit_category` varchar(10) DEFAULT NULL,
  `course_code` varchar(100) DEFAULT NULL,
  `course_title` text DEFAULT NULL,
  `id` int(8) NOT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `student_report_card_grades`
--

INSERT INTO `student_report_card_grades` (`syear`, `school_id`, `student_id`, `course_period_id`, `report_card_grade_id`, `report_card_comment_id`, `comment`, `grade_percent`, `marking_period_id`, `grade_letter`, `weighted_gp`, `unweighted_gp`, `gp_scale`, `gpa_cal`, `credit_attempted`, `credit_earned`, `credit_category`, `course_code`, `course_title`, `id`, `last_updated`, `updated_by`) VALUES
(2025, 1, 1, 1, 2, NULL, NULL, 85.00, '12', 'B', NULL, 3.000, 4.000, NULL, NULL, NULL, NULL, NULL, 'Attendance All', 1, '2025-10-27 08:31:42', NULL),
(2025, 1, 2, 1, 4, NULL, NULL, 65.00, '12', 'D', NULL, 1.000, 4.000, NULL, NULL, NULL, NULL, NULL, 'Attendance All', 2, '2025-10-27 08:32:29', NULL),
(2025, 1, 3, 4, 3, NULL, NULL, 75.00, '12', 'C', NULL, 2.000, 4.000, NULL, NULL, NULL, NULL, NULL, 'Algebra ll', 3, '2025-10-27 08:53:24', NULL),
(2025, 1, 7, 4, 1, NULL, NULL, 95.00, '12', 'A', NULL, 4.000, 4.000, NULL, NULL, NULL, NULL, NULL, 'Algebra ll', 4, '2025-10-27 08:53:24', NULL),
(2025, 1, 1, 2, 2, NULL, NULL, 85.00, '12', 'B', NULL, 3.000, 4.000, NULL, NULL, NULL, NULL, NULL, 'Reading', 5, '2025-10-27 08:53:57', NULL),
(2025, 1, 3, 1, 2, NULL, NULL, 85.00, '12', 'B', NULL, 3.000, 4.000, NULL, 1.500, 1.500, NULL, NULL, 'Attendance All', 6, '2025-10-27 08:54:04', NULL);

--
-- Triggers `student_report_card_grades`
--
DELIMITER $$
CREATE TRIGGER `student_report_card_grades_updated_by_before_insert` BEFORE INSERT ON `student_report_card_grades` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `student_report_card_grades_updated_by_before_update` BEFORE UPDATE ON `student_report_card_grades` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `td_student_report_card_grades` AFTER DELETE ON `student_report_card_grades` FOR EACH ROW SELECT CALC_GPA_MP(OLD.student_id, OLD.marking_period_id) INTO @return$$
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `ti_student_report_card_grades` AFTER INSERT ON `student_report_card_grades` FOR EACH ROW SELECT CALC_GPA_MP(NEW.student_id, NEW.marking_period_id) INTO @return$$
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `tu_student_report_card_grades` AFTER UPDATE ON `student_report_card_grades` FOR EACH ROW SELECT CALC_GPA_MP(NEW.student_id, NEW.marking_period_id) INTO @return$$
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `system_preference`
--

CREATE TABLE `system_preference` (
  `id` int(8) NOT NULL,
  `school_id` int(8) NOT NULL,
  `full_day_minute` int(8) DEFAULT NULL,
  `half_day_minute` int(8) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `system_preference`
--

INSERT INTO `system_preference` (`id`, `school_id`, `full_day_minute`, `half_day_minute`, `last_updated`, `updated_by`) VALUES
(1, 1, 5, 2, '2019-07-28 19:26:33', NULL);

--
-- Triggers `system_preference`
--
DELIMITER $$
CREATE TRIGGER `system_preference_updated_by_before_insert` BEFORE INSERT ON `system_preference` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `system_preference_updated_by_before_update` BEFORE UPDATE ON `system_preference` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `system_preference_misc`
--

CREATE TABLE `system_preference_misc` (
  `fail_count` decimal(5,0) NOT NULL DEFAULT 3,
  `activity_days` decimal(5,0) NOT NULL DEFAULT 30,
  `system_maintenance_switch` char(1) CHARACTER SET utf8 COLLATE utf8_bin DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Triggers `system_preference_misc`
--
DELIMITER $$
CREATE TRIGGER `system_preference_misc_updated_by_before_insert` BEFORE INSERT ON `system_preference_misc` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `system_preference_misc_updated_by_before_update` BEFORE UPDATE ON `system_preference_misc` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `teacher_reassignment`
--

CREATE TABLE `teacher_reassignment` (
  `course_period_id` int(11) NOT NULL,
  `teacher_id` int(11) NOT NULL,
  `assign_date` date NOT NULL,
  `modified_date` date NOT NULL,
  `pre_teacher_id` int(11) NOT NULL,
  `modified_by` int(11) NOT NULL,
  `updated` enum('Y','N') NOT NULL DEFAULT 'N',
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `teacher_reassignment`
--

INSERT INTO `teacher_reassignment` (`course_period_id`, `teacher_id`, `assign_date`, `modified_date`, `pre_teacher_id`, `modified_by`, `updated`, `last_updated`, `updated_by`) VALUES
(4, 5, '2026-01-23', '2026-01-23', 6, 1, 'Y', '2026-01-23 05:28:43', '1');

--
-- Triggers `teacher_reassignment`
--
DELIMITER $$
CREATE TRIGGER `teacher_reassignment_updated_by_before_insert` BEFORE INSERT ON `teacher_reassignment` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `teacher_reassignment_updated_by_before_update` BEFORE UPDATE ON `teacher_reassignment` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `temp_message_filepath_ws`
--

CREATE TABLE `temp_message_filepath_ws` (
  `id` int(11) NOT NULL,
  `keyval` varchar(100) NOT NULL,
  `filepath` varchar(255) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Stand-in structure for view `transcript_grades`
-- (See below for the actual view)
--
CREATE TABLE `transcript_grades` (
`school_id` int(8)
,`school_name` varchar(100)
,`mp_source` varchar(7)
,`mp_id` int(11)
,`mp_name` varchar(50)
,`syear` decimal(10,0)
,`posted` date
,`student_id` decimal(10,0)
,`gradelevel` varchar(100)
,`grade_letter` varchar(5)
,`gp_value` decimal(10,3)
,`weighting` decimal(10,3)
,`gp_scale` decimal(10,3)
,`credit_attempted` decimal(10,3)
,`credit_earned` decimal(10,3)
,`credit_category` varchar(10)
,`course_period_id` decimal(10,0)
,`course_name` text
,`course_short_name` varchar(25)
,`gpa_cal` varchar(2)
,`weighted_gpa` decimal(10,2)
,`unweighted_gpa` decimal(10,2)
,`gpa` decimal(10,2)
,`class_rank` decimal(10,0)
,`sort_order` decimal(10,0)
);

-- --------------------------------------------------------

--
-- Table structure for table `user_file_upload`
--

CREATE TABLE `user_file_upload` (
  `id` int(11) NOT NULL,
  `user_id` int(11) NOT NULL,
  `profile_id` int(11) NOT NULL,
  `school_id` int(11) NOT NULL,
  `syear` int(11) NOT NULL,
  `download_id` varchar(50) NOT NULL,
  `name` varchar(255) NOT NULL,
  `size` int(11) NOT NULL,
  `type` varchar(255) NOT NULL,
  `content` longblob NOT NULL,
  `file_info` varchar(255) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

--
-- Triggers `user_file_upload`
--
DELIMITER $$
CREATE TRIGGER `ti_user_file_upload` BEFORE INSERT ON `user_file_upload` FOR EACH ROW SET NEW.download_id = UUID()
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `user_profiles`
--

CREATE TABLE `user_profiles` (
  `id` int(8) NOT NULL,
  `profile` varchar(30) DEFAULT NULL,
  `title` varchar(100) DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

--
-- Dumping data for table `user_profiles`
--

INSERT INTO `user_profiles` (`id`, `profile`, `title`, `last_updated`, `updated_by`) VALUES
(0, 'admin', 'Super Administrator', '2022-09-27 13:54:07', NULL),
(1, 'admin', 'Administrator', '2019-07-28 08:26:33', NULL),
(2, 'teacher', 'Teacher', '2019-07-28 08:26:33', NULL),
(3, 'student', 'Student', '2019-07-28 08:26:33', NULL),
(4, 'parent', 'Parent', '2019-07-28 08:26:33', NULL),
(5, 'admin', 'Admin Asst', '2019-07-28 08:26:33', NULL),
(6, 'admin', 'Test', '2022-10-13 22:08:47', NULL);

--
-- Triggers `user_profiles`
--
DELIMITER $$
CREATE TRIGGER `user_profiles_updated_by_before_insert` BEFORE INSERT ON `user_profiles` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `user_profiles_updated_by_before_update` BEFORE UPDATE ON `user_profiles` FOR EACH ROW BEGIN SET new.updated_by=@userId; END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Structure for view `course_details`
--
DROP TABLE IF EXISTS `course_details`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `course_details`  AS SELECT `cp`.`school_id` AS `school_id`, `cp`.`syear` AS `syear`, `cp`.`marking_period_id` AS `marking_period_id`, `c`.`subject_id` AS `subject_id`, `cp`.`course_id` AS `course_id`, `cp`.`course_period_id` AS `course_period_id`, `cp`.`teacher_id` AS `teacher_id`, `cp`.`secondary_teacher_id` AS `secondary_teacher_id`, `c`.`title` AS `course_title`, `cp`.`title` AS `cp_title`, `cp`.`grade_scale_id` AS `grade_scale_id`, `cp`.`mp` AS `mp`, `cp`.`credits` AS `credits`, `cp`.`begin_date` AS `begin_date`, `cp`.`end_date` AS `end_date` FROM (`course_periods` `cp` join `courses` `c`) WHERE `cp`.`course_id` = `c`.`course_id` ;

-- --------------------------------------------------------

--
-- Structure for view `enroll_grade`
--
DROP TABLE IF EXISTS `enroll_grade`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `enroll_grade`  AS SELECT `e`.`id` AS `id`, `e`.`syear` AS `syear`, `e`.`school_id` AS `school_id`, `e`.`student_id` AS `student_id`, `e`.`start_date` AS `start_date`, `e`.`end_date` AS `end_date`, `sg`.`short_name` AS `short_name`, `sg`.`title` AS `title` FROM (`student_enrollment` `e` join `school_gradelevels` `sg`) WHERE `e`.`grade_id` = `sg`.`id` ;

-- --------------------------------------------------------

--
-- Structure for view `marking_periods`
--
DROP TABLE IF EXISTS `marking_periods`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `marking_periods`  AS SELECT `q`.`marking_period_id` AS `marking_period_id`, 'openSIS' AS `mp_source`, `q`.`syear` AS `syear`, `q`.`school_id` AS `school_id`, 'quarter' AS `mp_type`, `q`.`title` AS `title`, `q`.`short_name` AS `short_name`, `q`.`sort_order` AS `sort_order`, `q`.`semester_id` AS `parent_id`, `s`.`year_id` AS `grandparent_id`, `q`.`start_date` AS `start_date`, `q`.`end_date` AS `end_date`, `q`.`post_start_date` AS `post_start_date`, `q`.`post_end_date` AS `post_end_date`, `q`.`does_grades` AS `does_grades`, `q`.`does_exam` AS `does_exam`, `q`.`does_comments` AS `does_comments` FROM (`school_quarters` `q` join `school_semesters` `s` on(`q`.`semester_id` = `s`.`marking_period_id`))union select `school_semesters`.`marking_period_id` AS `marking_period_id`,'openSIS' AS `mp_source`,`school_semesters`.`syear` AS `syear`,`school_semesters`.`school_id` AS `school_id`,'semester' AS `mp_type`,`school_semesters`.`title` AS `title`,`school_semesters`.`short_name` AS `short_name`,`school_semesters`.`sort_order` AS `sort_order`,`school_semesters`.`year_id` AS `parent_id`,-1 AS `grandparent_id`,`school_semesters`.`start_date` AS `start_date`,`school_semesters`.`end_date` AS `end_date`,`school_semesters`.`post_start_date` AS `post_start_date`,`school_semesters`.`post_end_date` AS `post_end_date`,`school_semesters`.`does_grades` AS `does_grades`,`school_semesters`.`does_exam` AS `does_exam`,`school_semesters`.`does_comments` AS `does_comments` from `school_semesters` union select `school_years`.`marking_period_id` AS `marking_period_id`,'openSIS' AS `mp_source`,`school_years`.`syear` AS `syear`,`school_years`.`school_id` AS `school_id`,'year' AS `mp_type`,`school_years`.`title` AS `title`,`school_years`.`short_name` AS `short_name`,`school_years`.`sort_order` AS `sort_order`,-1 AS `parent_id`,-1 AS `grandparent_id`,`school_years`.`start_date` AS `start_date`,`school_years`.`end_date` AS `end_date`,`school_years`.`post_start_date` AS `post_start_date`,`school_years`.`post_end_date` AS `post_end_date`,`school_years`.`does_grades` AS `does_grades`,`school_years`.`does_exam` AS `does_exam`,`school_years`.`does_comments` AS `does_comments` from `school_years` union select `history_marking_periods`.`marking_period_id` AS `marking_period_id`,'History' AS `mp_source`,`history_marking_periods`.`syear` AS `syear`,`history_marking_periods`.`school_id` AS `school_id`,`history_marking_periods`.`mp_type` AS `mp_type`,`history_marking_periods`.`name` AS `title`,NULL AS `short_name`,NULL AS `sort_order`,`history_marking_periods`.`parent_id` AS `parent_id`,-1 AS `grandparent_id`,NULL AS `start_date`,`history_marking_periods`.`post_end_date` AS `end_date`,NULL AS `post_start_date`,`history_marking_periods`.`post_end_date` AS `post_end_date`,'Y' AS `does_grades`,NULL AS `does_exam`,NULL AS `does_comments` from `history_marking_periods`  ;

-- --------------------------------------------------------

--
-- Structure for view `transcript_grades`
--
DROP TABLE IF EXISTS `transcript_grades`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `transcript_grades`  AS SELECT `s`.`id` AS `school_id`, if(`mp`.`mp_source` = 'history',(select `history_school`.`school_name` from `history_school` where `history_school`.`student_id` = `rcg`.`student_id` and `history_school`.`marking_period_id` = `mp`.`marking_period_id`),`s`.`title`) AS `school_name`, `mp`.`mp_source` AS `mp_source`, `mp`.`marking_period_id` AS `mp_id`, `mp`.`title` AS `mp_name`, `mp`.`syear` AS `syear`, `mp`.`end_date` AS `posted`, `rcg`.`student_id` AS `student_id`, `sgc`.`grade_level_short` AS `gradelevel`, `rcg`.`grade_letter` AS `grade_letter`, `rcg`.`unweighted_gp` AS `gp_value`, `rcg`.`weighted_gp` AS `weighting`, `rcg`.`gp_scale` AS `gp_scale`, `rcg`.`credit_attempted` AS `credit_attempted`, `rcg`.`credit_earned` AS `credit_earned`, `rcg`.`credit_category` AS `credit_category`, `rcg`.`course_period_id` AS `course_period_id`, `rcg`.`course_title` AS `course_name`, (select `courses`.`short_name` from (`course_periods` join `courses`) where `course_periods`.`course_id` = `courses`.`course_id` and `course_periods`.`course_period_id` = `rcg`.`course_period_id`) AS `course_short_name`, `rcg`.`gpa_cal` AS `gpa_cal`, `sgc`.`weighted_gpa` AS `weighted_gpa`, `sgc`.`unweighted_gpa` AS `unweighted_gpa`, `sgc`.`gpa` AS `gpa`, `sgc`.`class_rank` AS `class_rank`, `mp`.`sort_order` AS `sort_order` FROM (((`student_report_card_grades` `rcg` join `marking_periods` `mp` on(`mp`.`marking_period_id` = `rcg`.`marking_period_id` and `mp`.`mp_type` in ('year','semester','quarter'))) join `student_gpa_calculated` `sgc` on(`sgc`.`student_id` = `rcg`.`student_id` and `sgc`.`marking_period_id` = `rcg`.`marking_period_id`)) join `schools` `s` on(`s`.`id` = `mp`.`school_id`)) ;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `api_info`
--
ALTER TABLE `api_info`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `attendance_calendar`
--
ALTER TABLE `attendance_calendar`
  ADD PRIMARY KEY (`syear`,`school_id`,`school_date`,`calendar_id`);

--
-- Indexes for table `attendance_codes`
--
ALTER TABLE `attendance_codes`
  ADD PRIMARY KEY (`id`),
  ADD KEY `attendance_codes_ind2` (`syear`,`school_id`) USING BTREE,
  ADD KEY `attendance_codes_ind3` (`short_name`) USING BTREE;

--
-- Indexes for table `attendance_code_categories`
--
ALTER TABLE `attendance_code_categories`
  ADD PRIMARY KEY (`id`),
  ADD KEY `attendance_code_categories_ind1` (`id`) USING BTREE,
  ADD KEY `attendance_code_categories_ind2` (`syear`,`school_id`) USING BTREE;

--
-- Indexes for table `attendance_day`
--
ALTER TABLE `attendance_day`
  ADD PRIMARY KEY (`student_id`,`school_date`);

--
-- Indexes for table `attendance_period`
--
ALTER TABLE `attendance_period`
  ADD PRIMARY KEY (`student_id`,`school_date`,`period_id`),
  ADD KEY `attendance_period_ind1` (`student_id`) USING BTREE,
  ADD KEY `attendance_period_ind2` (`period_id`) USING BTREE,
  ADD KEY `attendance_period_ind3` (`attendance_code`) USING BTREE,
  ADD KEY `attendance_period_ind4` (`school_date`) USING BTREE,
  ADD KEY `attendance_period_ind5` (`attendance_code`) USING BTREE;

--
-- Indexes for table `calendar_events`
--
ALTER TABLE `calendar_events`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `courses`
--
ALTER TABLE `courses`
  ADD PRIMARY KEY (`course_id`),
  ADD KEY `courses_ind1` (`course_id`,`syear`) USING BTREE,
  ADD KEY `courses_ind2` (`subject_id`) USING BTREE;

--
-- Indexes for table `course_periods`
--
ALTER TABLE `course_periods`
  ADD PRIMARY KEY (`course_period_id`),
  ADD KEY `course_periods_ind1` (`syear`) USING BTREE,
  ADD KEY `course_periods_ind2` (`course_id`,`course_weight`,`syear`,`school_id`) USING BTREE,
  ADD KEY `course_periods_ind3` (`course_period_id`) USING BTREE,
  ADD KEY `course_periods_ind5` (`parent_id`) USING BTREE;

--
-- Indexes for table `course_period_var`
--
ALTER TABLE `course_period_var`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `course_subjects`
--
ALTER TABLE `course_subjects`
  ADD PRIMARY KEY (`subject_id`),
  ADD KEY `course_subjects_ind1` (`syear`,`school_id`,`subject_id`) USING BTREE;

--
-- Indexes for table `custom_fields`
--
ALTER TABLE `custom_fields`
  ADD PRIMARY KEY (`id`),
  ADD KEY `address_desc_ind2` (`type`) USING BTREE,
  ADD KEY `address_fields_ind3` (`category_id`) USING BTREE,
  ADD KEY `custom_desc_ind` (`id`) USING BTREE,
  ADD KEY `custom_desc_ind2` (`type`) USING BTREE,
  ADD KEY `custom_fields_ind3` (`category_id`) USING BTREE,
  ADD KEY `people_desc_ind2` (`type`) USING BTREE,
  ADD KEY `people_fields_ind3` (`category_id`) USING BTREE;

--
-- Indexes for table `device_info`
--
ALTER TABLE `device_info`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `eligibility`
--
ALTER TABLE `eligibility`
  ADD KEY `eligibility_ind1` (`student_id`,`course_period_id`,`school_date`) USING BTREE;

--
-- Indexes for table `eligibility_activities`
--
ALTER TABLE `eligibility_activities`
  ADD PRIMARY KEY (`id`),
  ADD KEY `eligibility_activities_ind1` (`school_id`,`syear`) USING BTREE;

--
-- Indexes for table `eligibility_completed`
--
ALTER TABLE `eligibility_completed`
  ADD PRIMARY KEY (`staff_id`,`school_date`,`period_id`);

--
-- Indexes for table `ethnicity`
--
ALTER TABLE `ethnicity`
  ADD PRIMARY KEY (`ethnicity_id`);

--
-- Indexes for table `filters`
--
ALTER TABLE `filters`
  ADD PRIMARY KEY (`filter_id`);

--
-- Indexes for table `filter_fields`
--
ALTER TABLE `filter_fields`
  ADD PRIMARY KEY (`filter_field_id`);

--
-- Indexes for table `gradebook_assignments`
--
ALTER TABLE `gradebook_assignments`
  ADD PRIMARY KEY (`assignment_id`),
  ADD KEY `gradebook_assignment_types_ind1` (`staff_id`,`course_id`) USING BTREE,
  ADD KEY `gradebook_assignments_ind1` (`staff_id`,`marking_period_id`) USING BTREE,
  ADD KEY `gradebook_assignments_ind2` (`course_id`,`course_period_id`) USING BTREE,
  ADD KEY `gradebook_assignments_ind3` (`assignment_type_id`) USING BTREE;

--
-- Indexes for table `gradebook_assignment_types`
--
ALTER TABLE `gradebook_assignment_types`
  ADD PRIMARY KEY (`assignment_type_id`);

--
-- Indexes for table `gradebook_grades`
--
ALTER TABLE `gradebook_grades`
  ADD PRIMARY KEY (`student_id`,`assignment_id`,`course_period_id`),
  ADD KEY `gradebook_grades_ind1` (`assignment_id`) USING BTREE;

--
-- Indexes for table `grades_completed`
--
ALTER TABLE `grades_completed`
  ADD PRIMARY KEY (`staff_id`,`marking_period_id`,`period_id`);

--
-- Indexes for table `history_marking_periods`
--
ALTER TABLE `history_marking_periods`
  ADD PRIMARY KEY (`marking_period_id`),
  ADD KEY `history_marking_period_ind1` (`school_id`) USING BTREE,
  ADD KEY `history_marking_period_ind2` (`syear`) USING BTREE,
  ADD KEY `history_marking_period_ind3` (`mp_type`) USING BTREE;

--
-- Indexes for table `history_school`
--
ALTER TABLE `history_school`
  ADD PRIMARY KEY (`id`),
  ADD KEY `id` (`id`);

--
-- Indexes for table `honor_roll`
--
ALTER TABLE `honor_roll`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `language`
--
ALTER TABLE `language`
  ADD PRIMARY KEY (`language_id`);

--
-- Indexes for table `login_authentication`
--
ALTER TABLE `login_authentication`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `COMPOSITE` (`user_id`,`profile_id`),
  ADD KEY `idx_login_authentication_username_password` (`username`,`password`);

--
-- Indexes for table `login_message`
--
ALTER TABLE `login_message`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `login_records`
--
ALTER TABLE `login_records`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `log_maintain`
--
ALTER TABLE `log_maintain`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `mail_group`
--
ALTER TABLE `mail_group`
  ADD PRIMARY KEY (`group_id`),
  ADD KEY `mail_group_ind` (`school_id`) USING BTREE;

--
-- Indexes for table `mail_groupmembers`
--
ALTER TABLE `mail_groupmembers`
  ADD PRIMARY KEY (`id`),
  ADD KEY `mail_groupmembers_ind` (`school_id`) USING BTREE;

--
-- Indexes for table `marking_period_id_generator`
--
ALTER TABLE `marking_period_id_generator`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `medical_info`
--
ALTER TABLE `medical_info`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `missing_attendance`
--
ALTER TABLE `missing_attendance`
  ADD KEY `idx_appstart_check` (`course_period_id`,`period_id`,`syear`,`school_id`,`school_date`),
  ADD KEY `idx_missing_attendance_syear` (`syear`);

--
-- Indexes for table `msg_inbox`
--
ALTER TABLE `msg_inbox`
  ADD PRIMARY KEY (`mail_id`);

--
-- Indexes for table `msg_outbox`
--
ALTER TABLE `msg_outbox`
  ADD PRIMARY KEY (`mail_id`);

--
-- Indexes for table `people`
--
ALTER TABLE `people`
  ADD PRIMARY KEY (`staff_id`);

--
-- Indexes for table `people_fields`
--
ALTER TABLE `people_fields`
  ADD PRIMARY KEY (`id`),
  ADD KEY `people_desc_ind` (`id`) USING BTREE;

--
-- Indexes for table `people_field_categories`
--
ALTER TABLE `people_field_categories`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `portal_notes`
--
ALTER TABLE `portal_notes`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `program_config`
--
ALTER TABLE `program_config`
  ADD KEY `program_config_ind1` (`program`,`school_id`,`syear`) USING BTREE;

--
-- Indexes for table `program_user_config`
--
ALTER TABLE `program_user_config`
  ADD KEY `program_user_config_ind1` (`user_id`,`program`) USING BTREE;

--
-- Indexes for table `report_card_comments`
--
ALTER TABLE `report_card_comments`
  ADD PRIMARY KEY (`id`),
  ADD KEY `report_card_comments_ind1` (`syear`,`school_id`) USING BTREE;

--
-- Indexes for table `report_card_grades`
--
ALTER TABLE `report_card_grades`
  ADD PRIMARY KEY (`id`),
  ADD KEY `report_card_grades_ind1` (`syear`,`school_id`) USING BTREE;

--
-- Indexes for table `report_card_grade_scales`
--
ALTER TABLE `report_card_grade_scales`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `rooms`
--
ALTER TABLE `rooms`
  ADD PRIMARY KEY (`room_id`);

--
-- Indexes for table `schedule`
--
ALTER TABLE `schedule`
  ADD PRIMARY KEY (`id`),
  ADD KEY `schedule_ind1` (`course_id`,`course_weight`) USING BTREE,
  ADD KEY `schedule_ind2` (`course_period_id`) USING BTREE,
  ADD KEY `schedule_ind3` (`student_id`,`marking_period_id`,`start_date`,`end_date`) USING BTREE,
  ADD KEY `schedule_ind4` (`syear`,`school_id`) USING BTREE;

--
-- Indexes for table `schedule_requests`
--
ALTER TABLE `schedule_requests`
  ADD PRIMARY KEY (`request_id`),
  ADD KEY `schedule_requests_ind1` (`student_id`,`course_id`,`course_weight`,`syear`,`school_id`) USING BTREE,
  ADD KEY `schedule_requests_ind2` (`syear`,`school_id`) USING BTREE,
  ADD KEY `schedule_requests_ind3` (`course_id`,`course_weight`,`syear`,`school_id`) USING BTREE,
  ADD KEY `schedule_requests_ind4` (`with_teacher_id`) USING BTREE,
  ADD KEY `schedule_requests_ind5` (`not_teacher_id`) USING BTREE,
  ADD KEY `schedule_requests_ind6` (`with_period_id`) USING BTREE,
  ADD KEY `schedule_requests_ind7` (`not_period_id`) USING BTREE,
  ADD KEY `schedule_requests_ind8` (`request_id`) USING BTREE;

--
-- Indexes for table `schools`
--
ALTER TABLE `schools`
  ADD PRIMARY KEY (`id`),
  ADD KEY `schools_ind1` (`syear`) USING BTREE;

--
-- Indexes for table `school_calendars`
--
ALTER TABLE `school_calendars`
  ADD PRIMARY KEY (`calendar_id`);

--
-- Indexes for table `school_custom_fields`
--
ALTER TABLE `school_custom_fields`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `school_gradelevels`
--
ALTER TABLE `school_gradelevels`
  ADD PRIMARY KEY (`id`),
  ADD KEY `school_gradelevels_ind1` (`school_id`) USING BTREE;

--
-- Indexes for table `school_gradelevel_sections`
--
ALTER TABLE `school_gradelevel_sections`
  ADD PRIMARY KEY (`id`),
  ADD KEY `school_gradelevels_ind1` (`school_id`) USING BTREE;

--
-- Indexes for table `school_periods`
--
ALTER TABLE `school_periods`
  ADD PRIMARY KEY (`period_id`),
  ADD KEY `school_periods_ind1` (`period_id`,`syear`) USING BTREE;

--
-- Indexes for table `school_progress_periods`
--
ALTER TABLE `school_progress_periods`
  ADD PRIMARY KEY (`marking_period_id`),
  ADD KEY `school_progress_periods_ind1` (`quarter_id`) USING BTREE,
  ADD KEY `school_progress_periods_ind2` (`syear`,`school_id`,`start_date`,`end_date`) USING BTREE;

--
-- Indexes for table `school_quarters`
--
ALTER TABLE `school_quarters`
  ADD PRIMARY KEY (`marking_period_id`),
  ADD KEY `school_quarters_ind1` (`semester_id`) USING BTREE,
  ADD KEY `school_quarters_ind2` (`syear`,`school_id`,`start_date`,`end_date`) USING BTREE;

--
-- Indexes for table `school_semesters`
--
ALTER TABLE `school_semesters`
  ADD PRIMARY KEY (`marking_period_id`),
  ADD KEY `school_semesters_ind1` (`year_id`) USING BTREE,
  ADD KEY `school_semesters_ind2` (`syear`,`school_id`,`start_date`,`end_date`) USING BTREE;

--
-- Indexes for table `school_years`
--
ALTER TABLE `school_years`
  ADD PRIMARY KEY (`marking_period_id`),
  ADD KEY `school_years_ind2` (`syear`,`school_id`,`start_date`,`end_date`) USING BTREE;

--
-- Indexes for table `staff`
--
ALTER TABLE `staff`
  ADD PRIMARY KEY (`staff_id`),
  ADD KEY `staff_ind2` (`last_name`,`first_name`) USING BTREE;

--
-- Indexes for table `staff_address`
--
ALTER TABLE `staff_address`
  ADD PRIMARY KEY (`staff_address_id`),
  ADD UNIQUE KEY `staff_id` (`staff_id`);

--
-- Indexes for table `staff_certification`
--
ALTER TABLE `staff_certification`
  ADD PRIMARY KEY (`staff_certification_id`);

--
-- Indexes for table `staff_contact`
--
ALTER TABLE `staff_contact`
  ADD PRIMARY KEY (`staff_phone_id`),
  ADD UNIQUE KEY `staff_id` (`staff_id`);

--
-- Indexes for table `staff_emergency_contact`
--
ALTER TABLE `staff_emergency_contact`
  ADD PRIMARY KEY (`staff_emergency_contact_id`),
  ADD UNIQUE KEY `staff_id` (`staff_id`);

--
-- Indexes for table `staff_fields`
--
ALTER TABLE `staff_fields`
  ADD PRIMARY KEY (`id`),
  ADD KEY `staff_desc_ind1` (`id`) USING BTREE,
  ADD KEY `staff_desc_ind2` (`type`) USING BTREE,
  ADD KEY `staff_fields_ind3` (`category_id`) USING BTREE;

--
-- Indexes for table `staff_field_categories`
--
ALTER TABLE `staff_field_categories`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `staff_school_info`
--
ALTER TABLE `staff_school_info`
  ADD PRIMARY KEY (`staff_school_info_id`),
  ADD UNIQUE KEY `staff_id` (`staff_id`);

--
-- Indexes for table `staff_school_relationship`
--
ALTER TABLE `staff_school_relationship`
  ADD PRIMARY KEY (`staff_id`,`school_id`,`syear`);

--
-- Indexes for table `students`
--
ALTER TABLE `students`
  ADD PRIMARY KEY (`student_id`),
  ADD KEY `name` (`last_name`,`first_name`,`middle_name`) USING BTREE,
  ADD KEY `idx_students_search` (`is_disable`) COMMENT 'Student Info -> search all';

--
-- Indexes for table `students_join_people`
--
ALTER TABLE `students_join_people`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `student_address`
--
ALTER TABLE `student_address`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `student_eligibility_activities`
--
ALTER TABLE `student_eligibility_activities`
  ADD KEY `student_eligibility_activities_ind1` (`student_id`) USING BTREE;

--
-- Indexes for table `student_enrollment`
--
ALTER TABLE `student_enrollment`
  ADD PRIMARY KEY (`id`),
  ADD KEY `student_enrollment_1` (`student_id`,`enrollment_code`) USING BTREE,
  ADD KEY `student_enrollment_2` (`grade_id`) USING BTREE,
  ADD KEY `student_enrollment_3` (`syear`,`student_id`,`school_id`,`grade_id`) USING BTREE,
  ADD KEY `student_enrollment_6` (`syear`,`student_id`,`start_date`,`end_date`) USING BTREE,
  ADD KEY `student_enrollment_7` (`school_id`) USING BTREE,
  ADD KEY `idx_student_search` (`school_id`,`syear`,`start_date`,`end_date`,`drop_code`) COMMENT 'Student Info -> search all';

--
-- Indexes for table `student_enrollment_codes`
--
ALTER TABLE `student_enrollment_codes`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `student_field_categories`
--
ALTER TABLE `student_field_categories`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `student_goal`
--
ALTER TABLE `student_goal`
  ADD PRIMARY KEY (`goal_id`);

--
-- Indexes for table `student_goal_progress`
--
ALTER TABLE `student_goal_progress`
  ADD PRIMARY KEY (`progress_id`);

--
-- Indexes for table `student_gpa_calculated`
--
ALTER TABLE `student_gpa_calculated`
  ADD KEY `student_gpa_calculated_ind1` (`marking_period_id`,`student_id`) USING BTREE;

--
-- Indexes for table `student_immunization`
--
ALTER TABLE `student_immunization`
  ADD PRIMARY KEY (`id`),
  ADD KEY `student_medical_ind1` (`student_id`) USING BTREE;

--
-- Indexes for table `student_medical_alerts`
--
ALTER TABLE `student_medical_alerts`
  ADD PRIMARY KEY (`id`),
  ADD KEY `student_medical_alerts_ind1` (`student_id`) USING BTREE;

--
-- Indexes for table `student_medical_notes`
--
ALTER TABLE `student_medical_notes`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `student_medical_visits`
--
ALTER TABLE `student_medical_visits`
  ADD PRIMARY KEY (`id`),
  ADD KEY `student_medical_visits_ind1` (`student_id`) USING BTREE;

--
-- Indexes for table `student_mp_comments`
--
ALTER TABLE `student_mp_comments`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `student_report_card_comments`
--
ALTER TABLE `student_report_card_comments`
  ADD PRIMARY KEY (`syear`,`student_id`,`course_period_id`,`marking_period_id`,`report_card_comment_id`),
  ADD KEY `student_report_card_comments_ind1` (`school_id`) USING BTREE;

--
-- Indexes for table `student_report_card_grades`
--
ALTER TABLE `student_report_card_grades`
  ADD PRIMARY KEY (`id`),
  ADD KEY `student_report_card_grades_ind1` (`school_id`) USING BTREE,
  ADD KEY `student_report_card_grades_ind2` (`student_id`) USING BTREE,
  ADD KEY `student_report_card_grades_ind3` (`course_period_id`) USING BTREE,
  ADD KEY `student_report_card_grades_ind4` (`marking_period_id`) USING BTREE,
  ADD KEY `student_report_card_grades_ind5` (`report_card_grade_id`),
  ADD KEY `student_report_card_grades_ind6` (`report_card_comment_id`),
  ADD KEY `idx_srcg_comb1` (`student_id`,`course_period_id`,`marking_period_id`),
  ADD KEY `idx_srcg_comb2` (`course_period_id`,`marking_period_id`);

--
-- Indexes for table `system_preference`
--
ALTER TABLE `system_preference`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `temp_message_filepath_ws`
--
ALTER TABLE `temp_message_filepath_ws`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `user_file_upload`
--
ALTER TABLE `user_file_upload`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `user_profiles`
--
ALTER TABLE `user_profiles`
  ADD PRIMARY KEY (`id`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `api_info`
--
ALTER TABLE `api_info`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `attendance_codes`
--
ALTER TABLE `attendance_codes`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `attendance_code_categories`
--
ALTER TABLE `attendance_code_categories`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `calendar_events`
--
ALTER TABLE `calendar_events`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `courses`
--
ALTER TABLE `courses`
  MODIFY `course_id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=34;

--
-- AUTO_INCREMENT for table `course_periods`
--
ALTER TABLE `course_periods`
  MODIFY `course_period_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=27;

--
-- AUTO_INCREMENT for table `course_period_var`
--
ALTER TABLE `course_period_var`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `course_subjects`
--
ALTER TABLE `course_subjects`
  MODIFY `subject_id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT for table `custom_fields`
--
ALTER TABLE `custom_fields`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `device_info`
--
ALTER TABLE `device_info`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `eligibility_activities`
--
ALTER TABLE `eligibility_activities`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ethnicity`
--
ALTER TABLE `ethnicity`
  MODIFY `ethnicity_id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=16;

--
-- AUTO_INCREMENT for table `filters`
--
ALTER TABLE `filters`
  MODIFY `filter_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `filter_fields`
--
ALTER TABLE `filter_fields`
  MODIFY `filter_field_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `gradebook_assignments`
--
ALTER TABLE `gradebook_assignments`
  MODIFY `assignment_id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=27;

--
-- AUTO_INCREMENT for table `gradebook_assignment_types`
--
ALTER TABLE `gradebook_assignment_types`
  MODIFY `assignment_type_id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `history_school`
--
ALTER TABLE `history_school`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `honor_roll`
--
ALTER TABLE `honor_roll`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `language`
--
ALTER TABLE `language`
  MODIFY `language_id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=22;

--
-- AUTO_INCREMENT for table `login_authentication`
--
ALTER TABLE `login_authentication`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=41;

--
-- AUTO_INCREMENT for table `login_message`
--
ALTER TABLE `login_message`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `login_records`
--
ALTER TABLE `login_records`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=138;

--
-- AUTO_INCREMENT for table `log_maintain`
--
ALTER TABLE `log_maintain`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=29;

--
-- AUTO_INCREMENT for table `mail_group`
--
ALTER TABLE `mail_group`
  MODIFY `group_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `mail_groupmembers`
--
ALTER TABLE `mail_groupmembers`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `marking_period_id_generator`
--
ALTER TABLE `marking_period_id_generator`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=25;

--
-- AUTO_INCREMENT for table `medical_info`
--
ALTER TABLE `medical_info`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=16;

--
-- AUTO_INCREMENT for table `msg_inbox`
--
ALTER TABLE `msg_inbox`
  MODIFY `mail_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `msg_outbox`
--
ALTER TABLE `msg_outbox`
  MODIFY `mail_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `people`
--
ALTER TABLE `people`
  MODIFY `staff_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `people_fields`
--
ALTER TABLE `people_fields`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `people_field_categories`
--
ALTER TABLE `people_field_categories`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `portal_notes`
--
ALTER TABLE `portal_notes`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `report_card_comments`
--
ALTER TABLE `report_card_comments`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `report_card_grades`
--
ALTER TABLE `report_card_grades`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT for table `report_card_grade_scales`
--
ALTER TABLE `report_card_grade_scales`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `rooms`
--
ALTER TABLE `rooms`
  MODIFY `room_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=9;

--
-- AUTO_INCREMENT for table `schedule`
--
ALTER TABLE `schedule`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=38;

--
-- AUTO_INCREMENT for table `schedule_requests`
--
ALTER TABLE `schedule_requests`
  MODIFY `request_id` int(8) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `schools`
--
ALTER TABLE `schools`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `school_calendars`
--
ALTER TABLE `school_calendars`
  MODIFY `calendar_id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `school_custom_fields`
--
ALTER TABLE `school_custom_fields`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `school_gradelevels`
--
ALTER TABLE `school_gradelevels`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `school_gradelevel_sections`
--
ALTER TABLE `school_gradelevel_sections`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `school_periods`
--
ALTER TABLE `school_periods`
  MODIFY `period_id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=9;

--
-- AUTO_INCREMENT for table `staff`
--
ALTER TABLE `staff`
  MODIFY `staff_id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=27;

--
-- AUTO_INCREMENT for table `staff_address`
--
ALTER TABLE `staff_address`
  MODIFY `staff_address_id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `staff_certification`
--
ALTER TABLE `staff_certification`
  MODIFY `staff_certification_id` int(8) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `staff_contact`
--
ALTER TABLE `staff_contact`
  MODIFY `staff_phone_id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `staff_emergency_contact`
--
ALTER TABLE `staff_emergency_contact`
  MODIFY `staff_emergency_contact_id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `staff_fields`
--
ALTER TABLE `staff_fields`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `staff_field_categories`
--
ALTER TABLE `staff_field_categories`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT for table `staff_school_info`
--
ALTER TABLE `staff_school_info`
  MODIFY `staff_school_info_id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- AUTO_INCREMENT for table `students`
--
ALTER TABLE `students`
  MODIFY `student_id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=40;

--
-- AUTO_INCREMENT for table `students_join_people`
--
ALTER TABLE `students_join_people`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `student_address`
--
ALTER TABLE `student_address`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `student_enrollment`
--
ALTER TABLE `student_enrollment`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=40;

--
-- AUTO_INCREMENT for table `student_enrollment_codes`
--
ALTER TABLE `student_enrollment_codes`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `student_field_categories`
--
ALTER TABLE `student_field_categories`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- AUTO_INCREMENT for table `student_goal`
--
ALTER TABLE `student_goal`
  MODIFY `goal_id` int(8) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `student_goal_progress`
--
ALTER TABLE `student_goal_progress`
  MODIFY `progress_id` int(8) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `student_immunization`
--
ALTER TABLE `student_immunization`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `student_medical_alerts`
--
ALTER TABLE `student_medical_alerts`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `student_medical_notes`
--
ALTER TABLE `student_medical_notes`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `student_medical_visits`
--
ALTER TABLE `student_medical_visits`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `student_mp_comments`
--
ALTER TABLE `student_mp_comments`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `student_report_card_grades`
--
ALTER TABLE `student_report_card_grades`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT for table `system_preference`
--
ALTER TABLE `system_preference`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `temp_message_filepath_ws`
--
ALTER TABLE `temp_message_filepath_ws`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `user_file_upload`
--
ALTER TABLE `user_file_upload`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `user_profiles`
--
ALTER TABLE `user_profiles`
  MODIFY `id` int(8) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

DELIMITER $$
--
-- Events
--
CREATE DEFINER=`root`@`localhost` EVENT `ES_HANDLER_MISSING_ATTENDANCE` ON SCHEDULE EVERY 1 DAY STARTS '2026-01-24 00:00:00' ON COMPLETION NOT PRESERVE ENABLE DO CALL CALC_MISSING_ATTENDANCE()$$

CREATE DEFINER=`root`@`localhost` EVENT `ES_HANDLER_TEACHER_REASSIGNMENT` ON SCHEDULE EVERY 1 DAY STARTS '2026-01-24 00:00:00' ON COMPLETION NOT PRESERVE ENABLE DO CALL EXEC_TEACHER_REASSIGNMENT()$$

DELIMITER ;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;

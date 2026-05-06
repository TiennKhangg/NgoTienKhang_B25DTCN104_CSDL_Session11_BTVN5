DELIMITER //
CREATE PROCEDURE FindAvailableBed(
    IN p_dept_id INT,
    OUT o_bed_id INT
)
BEGIN
    SELECT Bed_ID
    INTO o_bed_id
    FROM Beds
    WHERE Dept_ID = p_dept_id
      AND Status = 'AVAILABLE'
    LIMIT 1;
END //
DELIMITER ;

DELIMITER //
CREATE PROCEDURE TransferPatientBed(
    IN p_patient_id INT,
    IN p_target_dept_id INT,
    OUT o_new_bed_id INT,
    OUT o_message VARCHAR(255)
)
BEGIN
    DECLARE v_current_bed INT;
    DECLARE v_status VARCHAR(50);
    DECLARE v_dept_name VARCHAR(100);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET o_message = 'System error - transaction rolled back';
    END;
    SELECT Dept_Name INTO v_dept_name
    FROM Departments
    WHERE Dept_ID = p_target_dept_id;

    IF v_dept_name IS NULL THEN
        SET o_message = 'Error: Department does not exist';
        SET o_new_bed_id = NULL;
    ELSE
        SELECT Status, Bed_ID INTO v_status, v_current_bed
        FROM Patients
        WHERE Patient_ID = p_patient_id;
        IF v_status IS NULL THEN
            SET o_message = 'Error: Patient not found';
            SET o_new_bed_id = NULL;
        ELSEIF v_status = 'Completed' THEN
            SET o_message = 'Error: Patient already discharged';
            SET o_new_bed_id = NULL;
        ELSE
            START TRANSACTION;
            CALL FindAvailableBed(p_target_dept_id, o_new_bed_id);
            IF o_new_bed_id IS NULL THEN
                ROLLBACK;
                SET o_message = CONCAT('Rejected: Department ', v_dept_name, ' is full');
            ELSE
                SELECT Bed_ID INTO o_new_bed_id
                FROM Beds
                WHERE Bed_ID = o_new_bed_id
                FOR UPDATE;
                UPDATE Beds
                SET Status = 'AVAILABLE'
                WHERE Bed_ID = v_current_bed;
                UPDATE Patients
                SET Bed_ID = o_new_bed_id
                WHERE Patient_ID = p_patient_id;
                UPDATE Beds
                SET Status = 'OCCUPIED'
                WHERE Bed_ID = o_new_bed_id;
                COMMIT;
                SET o_message = 'Transfer successful';
            END IF;
        END IF;
    END IF;
END //

DELIMITER ;
CALL TransferPatientBed(1, 2, @bed, @msg);
SELECT @bed, @msg;
CALL TransferPatientBed(1, 99, @bed, @msg); 
SELECT @bed, @msg;
CALL TransferPatientBed(5, 2, @bed, @msg);
SELECT @bed, @msg;
CALL TransferPatientBed(1, 9999, @bed, @msg);
SELECT @bed, @msg;
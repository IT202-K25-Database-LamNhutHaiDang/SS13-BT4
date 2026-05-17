DROP DATABASE IF EXISTS RikkeiClinicDB;
CREATE DATABASE RikkeiClinicDB;
USE RikkeiClinicDB;

CREATE TABLE Patients (
    patient_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(15) UNIQUE NOT NULL
);

CREATE TABLE Employees (
    employee_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    position VARCHAR(50) NOT NULL
);

CREATE TABLE Appointments (
    appointment_id INT PRIMARY KEY,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    appointment_date DATETIME NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Pending',

    FOREIGN KEY (patient_id)
        REFERENCES Patients(patient_id),

    FOREIGN KEY (doctor_id)
        REFERENCES Employees(employee_id)
);

INSERT INTO Patients VALUES
(1, 'Nguyen Van An', '0901111222'),
(2, 'Tran Thi Binh', '0912222333'),
(3, 'Le Hoang Cuong', '0923333444'),
(4, 'Pham Gia Bao', '0934444555');

INSERT INTO Employees VALUES
(101, 'Dr. Hoang Minh', 'Doctor'),
(102, 'Dr. Lan Anh', 'Doctor');

INSERT INTO Appointments
(appointment_id, patient_id, doctor_id, appointment_date, status)
VALUES
(104, 1, 101, '2026-07-20 08:00:00', 'Pending'),
(105, 2, 101, '2026-07-20 09:00:00', 'Completed'),
(106, 3, 101, '2026-07-20 10:00:00', 'Cancelled'),
(107, 4, 102, '2026-07-20 08:00:00', 'Pending');

-- PHÂN TÍCH KỸ THUẬT

/*
1. Cần tạo 2 Trigger:
- BEFORE INSERT
- BEFORE UPDATE

2. Lý do dùng BEFORE:
- Chặn giao dịch trước khi ghi dữ liệu xuống bảng

3. Logic kiểm tra:
- Nếu tồn tại lịch khám:
    + cùng doctor_id
    + cùng appointment_date
    + status <> 'Cancelled'
=> báo lỗi trùng lịch

4. Ngoại lệ 1:
status = 'Cancelled'
=> bỏ qua, xem như khung giờ trống

5. Ngoại lệ 2:
Khi UPDATE chính record đó
=> loại trừ chính nó bằng:

appointment_id <> OLD.appointment_id
*/

-- TRIGGER 1: CHỐNG TRÙNG LỊCH KHI INSERT

DELIMITER //

CREATE TRIGGER PreventDoctorDoubleBooking_Insert
BEFORE INSERT ON Appointments
FOR EACH ROW
BEGIN

    DECLARE existing_count INT;

    -- KIỂM TRA TRÙNG LỊCH

    SELECT COUNT(*)
    INTO existing_count
    FROM Appointments
    WHERE doctor_id = NEW.doctor_id
        AND appointment_date = NEW.appointment_date
        AND status <> 'Cancelled';

    -- NẾU ĐÃ TỒN TẠI

    IF existing_count > 0 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
        'Loi: Bac si da co lich hen vao khung gio nay';

    END IF;

END //

DELIMITER ;

-- TRIGGER 2: CHỐNG TRÙNG LỊCH KHI UPDATE

DELIMITER //

CREATE TRIGGER PreventDoctorDoubleBooking_Update
BEFORE UPDATE ON Appointments
FOR EACH ROW
BEGIN

    DECLARE existing_count INT;

    -- KIỂM TRA TRÙNG LỊCH

    SELECT COUNT(*)
    INTO existing_count
    FROM Appointments
    WHERE doctor_id = NEW.doctor_id
        AND appointment_date = NEW.appointment_date
        AND status <> 'Cancelled'

        -- Ngoại lệ 2:
        -- Bỏ qua chính record hiện tại
        AND appointment_id <> OLD.appointment_id;

    -- NẾU ĐÃ TỒN TẠI

    IF existing_count > 0 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
        'Loi: Bac si da co lich hen vao khung gio nay';

    END IF;

END //

DELIMITER ;

-- KIỂM THỬ NGHIỆM THU

-- TEST 1
-- KHUNG GIỜ TRỐNG
-- INSERT THÀNH CÔNG

INSERT INTO Appointments
VALUES
(108, 2, 101, '2026-07-20 11:00:00', 'Pending');

-- Thành công


-- TEST 2
-- KHUNG GIỜ ĐÃ CÓ PENDING
-- BỊ CHẶN

INSERT INTO Appointments
VALUES
(109, 3, 101, '2026-07-20 08:00:00', 'Pending');

-- ERROR 1644 (45000):
-- Loi: Bac si da co lich hen vao khung gio nay

-- TEST 3
-- KHUNG GIỜ CHỈ CÓ CANCELLED
-- ĐƯỢC PHÉP INSERT

INSERT INTO Appointments
VALUES
(110, 1, 101, '2026-07-20 10:00:00', 'Pending');

-- Thành công
-- Vì lịch 10:00 trước đó là Cancelled

-- TEST 4
-- UPDATE STATUS
-- Pending -> Completed
-- KHÔNG BỊ NHẬN DIỆN NHẦM

UPDATE Appointments
SET status = 'Completed'
WHERE appointment_id = 104;

-- Thành công

-- XEM DỮ LIỆU CUỐI CÙNG

SELECT
    appointment_id,
    patient_id,
    doctor_id,
    appointment_date,
    status
FROM Appointments
ORDER BY appointment_id;
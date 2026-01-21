
drop database if exists clinic_management_007;
create database clinic_management_007 character set utf8mb4 collate utf8mb4_unicode_ci;
use clinic_management_007;

-- phan 1: ddl (5 bang)

create table patients (
  patient_id int auto_increment primary key,
  full_name varchar(100) not null,
  date_of_birth date not null,
  gender enum('male','female','other') default 'other',
  phone_number varchar(20) not null unique,
  address varchar(255),
  created_at datetime default current_timestamp
) engine=innodb;

create table doctors (
  doctor_id int auto_increment primary key,
  full_name varchar(100) not null,
  specialty varchar(60) not null,
  phone_number varchar(20) unique,
  rating decimal(3,1) not null default 0.0,
  created_at datetime default current_timestamp,
  constraint chk_doctor_rating check (rating >= 0.0 and rating <= 5.0)
) engine=innodb;

create table appointments (
  appointment_id int auto_increment primary key,
  patient_id int not null,
  doctor_id int not null,
  appointment_time datetime not null,
  status enum('scheduled','completed','cancelled') not null default 'scheduled',
  fee decimal(12,0) not null default 0,
  created_at datetime default current_timestamp,
  constraint fk_appointments_patient foreign key (patient_id) references patients(patient_id),
  constraint fk_appointments_doctor foreign key (doctor_id) references doctors(doctor_id),
  constraint chk_appointment_fee check (fee >= 0)
) engine=innodb;

create table medical_records (
  record_id int auto_increment primary key,
  appointment_id int not null unique,
  diagnosis varchar(255),
  prescription text,
  note text,
  created_at datetime default current_timestamp,
  constraint fk_records_appointment foreign key (appointment_id) references appointments(appointment_id)
) engine=innodb;

create table visit_log (
  log_id int auto_increment primary key,
  record_id int not null,
  appointment_id int not null,
  doctor_id int not null,
  note varchar(255) not null,
  log_time datetime not null default current_timestamp,
  constraint fk_visitlog_record foreign key (record_id) references medical_records(record_id),
  constraint fk_visitlog_appointment foreign key (appointment_id) references appointments(appointment_id),
  constraint fk_visitlog_doctor foreign key (doctor_id) references doctors(doctor_id)
) engine=innodb;

-- phan 2: dml (insert / update / delete)

-- du lieu mau tu tao (ban thay bang du lieu mau trong lark docs neu co)
insert into patients (full_name, date_of_birth, gender, phone_number, address) values
('nguyen van an', '1999-03-12', 'male',   '0901234567', 'ha noi'),
('tran thi binh', '2001-11-25', 'female','0909998888', 'da nang'),
('le quang cuong', '1997-07-02', 'male',  '0912345678', 'tp hcm'),
('pham thi dao',   '1988-01-15', 'female','0905554444', 'hai phong');

insert into doctors (full_name, specialty, phone_number, rating) values
('bs. vo minh khang', 'noi', '0987000001', 4.8),
('bs. ngo thu ha',    'nhi', '0987000002', 4.6),
('bs. pham duc long', 'da lieu', '0987000003', 4.9);

insert into appointments (patient_id, doctor_id, appointment_time, status, fee) values
(1, 1, '2024-05-18 09:00:00', 'completed', 300000),
(2, 2, '2024-05-19 10:30:00', 'scheduled', 250000),
(3, 1, '2024-05-19 14:00:00', 'completed', 400000),
(4, 3, '2024-05-10 08:00:00', 'completed', 350000),
(1, 3, '2024-06-01 15:00:00', 'cancelled', 500000);

insert into medical_records (appointment_id, diagnosis, prescription, note) values
(1, 'cam lanh', 'uong nuoc am', 'tai kham neu sot'),
(3, 'dau da day', 'thuoc giam dau + an nhe', 'tranh do cay'),
(4, 'viem da', 'boi thuoc theo don', 'giu ve sinh da');

insert into visit_log (record_id, appointment_id, doctor_id, note, log_time) values
(1, 1, 1, 'visit completed', '2024-05-18 09:45:00'),
(2, 3, 1, 'visit completed', '2024-05-19 14:30:00'),
(3, 4, 3, 'visit completed', '2024-05-10 08:40:00'),
(3, 4, 3, 'follow-up note',  '2024-05-12 09:00:00');

-- cau 2: update & delete
-- 1) tang 10% phi kham cho appointments:
-- update appointments a
-- join patients p on p.patient_id = a.patient_id
-- set a.fee = round(a.fee * 1.10, 0)
-- where a.status = 'completed'
--   and year(p.date_of_birth) < 2000;

-- 2) xoa visit_log co log_time truoc 20/05/2024
-- delete from visit_log
-- where log_time < '2024-05-20';

-- phan 3: truy van co ban

-- cau 1: bac si rating > 4.7 hoac thuoc chuyen khoa "nhi"
select full_name, specialty, rating
from doctors
where rating > 4.7
   or specialty = 'nhi';

-- cau 2: benh nhan co dob trong [1998-01-01, 2001-12-31] va sdt bat dau bang "090"
select full_name, phone_number
from patients
where date_of_birth between '1998-01-01' and '2001-12-31'
  and phone_number like '090%';

-- cau 3: liet ke appointment_id, appointment_time, fee
-- sap xep fee giam dan, chi hien thi 2 phieu o trang thu hai (page size = 2)
select appointment_id, appointment_time, fee
from appointments
order by fee desc
limit 2 offset 2;

-- phan 4: truy van nang cao

-- cau 1: thong tin kham (benh nhan, bac si, chuyen khoa, phi, thoi diem)
select
  p.full_name as patient_full_name,
  d.full_name as doctor_full_name,
  d.specialty,
  a.fee,
  a.appointment_time
from appointments a
join patients p on p.patient_id = a.patient_id
join doctors d  on d.doctor_id  = a.doctor_id;

-- cau 2: bac si + tong phi completed, chi hien thi tong > 500000
select
  d.full_name,
  sum(a.fee) as total_completed_fee
from doctors d
join appointments a on a.doctor_id = d.doctor_id
where a.status = 'completed'
group by d.doctor_id, d.full_name
having sum(a.fee) > 500000;

-- cau 3: bac si co rating cao nhat
select doctor_id, full_name, rating
from doctors
where rating = (select max(rating) from doctors);

-- phan 5: index & view

-- cau 1: index tren appointments theo (status, fee)
create index idx_appointments_status_fee on appointments(status, fee);

-- cau 2: view: ho ten bac si, tong so phieu hen (khong tinh bi huy), tong doanh thu (khong tinh bi huy)
drop view if exists vw_doctor_kpi;
create view vw_doctor_kpi as
select
  d.doctor_id,
  d.full_name,
  count(case when a.status <> 'cancelled' then 1 end) as total_appointments,
  coalesce(sum(case when a.status <> 'cancelled' then a.fee end), 0) as total_revenue
from doctors d
left join appointments a on a.doctor_id = d.doctor_id
group by d.doctor_id, d.full_name;

-- phan 6: trigger

drop trigger if exists trg_appointments_to_visitlog_on_completed_update;
delimiter $$

create trigger trg_appointments_to_visitlog_on_completed_update
after update on appointments
for each row
begin
  declare v_record_id int;

  if old.status <> 'completed' and new.status = 'completed' then
    -- lay record tuong ung voi appointment
    select mr.record_id into v_record_id
    from medical_records mr
    where mr.appointment_id = new.appointment_id
    limit 1;

    -- neu chua co medical_record thi tao moi de co record_id
    if v_record_id is null then
      insert into medical_records (appointment_id, diagnosis, prescription, note)
      values (new.appointment_id, null, null, 'auto created by trigger');
      set v_record_id = last_insert_id();
    end if;

    insert into visit_log (record_id, appointment_id, doctor_id, note, log_time)
    values (v_record_id, new.appointment_id, new.doctor_id, 'visit completed', now());
  end if;
end$$

delimiter ;

drop trigger if exists trg_doctor_rating_on_completed_insert;
delimiter $$

create trigger trg_doctor_rating_on_completed_insert
after insert on appointments
for each row
begin
  if new.status = 'completed' then
    update doctors
    set rating = least(5.0, rating + 0.1)
    where doctor_id = new.doctor_id;
  end if;
end$$

delimiter ;

-- phan 7: stored procedure

drop procedure if exists sp_doctor_revenue_level;
delimiter $$

create procedure sp_doctor_revenue_level(
  in  p_doctor_id int,
  out p_message varchar(20)
)
begin
  declare v_total decimal(12,0);

  select coalesce(sum(fee), 0) into v_total
  from appointments
  where doctor_id = p_doctor_id
    and status = 'completed';

  if v_total > 1000000 then
    set p_message = 'high revenue';
  elseif v_total = 1000000 then
    set p_message = 'target met';
  else
    set p_message = 'normal';
  end if;
end$$

delimiter ;

drop procedure if exists sp_reassign_doctor_for_appointment;
delimiter $$

create procedure sp_reassign_doctor_for_appointment(
  in p_appointment_id int,
  in p_new_doctor_id int
)
begin
  declare v_record_id int;

  declare exit handler for sqlexception
  begin
    rollback;
    signal sqlstate '45000' set message_text = 'reassign failed - transaction rolled back';
  end;

  start transaction;

  update appointments
  set doctor_id = p_new_doctor_id
  where appointment_id = p_appointment_id;

  if row_count() = 0 then
    signal sqlstate '45000' set message_text = 'appointment not found';
  end if;

  select mr.record_id into v_record_id
  from medical_records mr
  where mr.appointment_id = p_appointment_id
  limit 1;

  if v_record_id is null then
    insert into medical_records (appointment_id, diagnosis, prescription, note)
    values (p_appointment_id, null, null, 'auto created by procedure');
    set v_record_id = last_insert_id();
  end if;

  insert into visit_log (record_id, appointment_id, doctor_id, note, log_time)
  values (v_record_id, p_appointment_id, p_new_doctor_id, 'doctor reassigned', now());

  commit;
end$$

delimiter ;


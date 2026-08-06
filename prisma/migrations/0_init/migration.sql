Loaded Prisma config from prisma.config.ts.

-- CreateTable
CREATE TABLE `municipalities` (
    `code` CHAR(1) NOT NULL,
    `name` VARCHAR(50) NOT NULL,

    UNIQUE INDEX `uq_municipalities_name`(`name`),
    PRIMARY KEY (`code`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `barangays` (
    `barangay_id` INTEGER UNSIGNED NOT NULL AUTO_INCREMENT,
    `municipality_code` CHAR(1) NOT NULL,
    `name` VARCHAR(100) NOT NULL,

    UNIQUE INDEX `uq_barangays_muni_name`(`municipality_code`, `name`),
    PRIMARY KEY (`barangay_id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `users` (
    `user_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `lname` VARCHAR(100) NOT NULL,
    `fname` VARCHAR(100) NOT NULL,
    `mname` VARCHAR(100) NULL,
    `dob` DATE NOT NULL,
    `gender` ENUM('Male', 'Female', 'Other') NOT NULL,
    `mobile` VARCHAR(11) NOT NULL,
    `municipality_code` CHAR(1) NOT NULL,
    `barangay_id` INTEGER UNSIGNED NOT NULL,
    `religion` VARCHAR(100) NULL,
    `nationality` VARCHAR(50) NOT NULL DEFAULT 'Filipino',
    `email` VARCHAR(255) NOT NULL,
    `username` VARCHAR(30) NOT NULL,
    `password_hash` VARCHAR(255) NOT NULL,
    `profile_image` VARCHAR(255) NULL,
    `status` ENUM('Pending', 'Active', 'Inactive') NOT NULL DEFAULT 'Pending',
    `role` ENUM('User', 'Staff', 'Admin') NOT NULL DEFAULT 'User',
    `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    `updated_at` DATETIME(6) NOT NULL,

    UNIQUE INDEX `uq_users_email`(`email`),
    UNIQUE INDEX `uq_users_username`(`username`),
    INDEX `idx_users_status`(`status`),
    INDEX `idx_users_municipality`(`municipality_code`),
    PRIMARY KEY (`user_id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `password_reset_tokens` (
    `token_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `user_id` BIGINT UNSIGNED NOT NULL,
    `token_hash` CHAR(64) NOT NULL,
    `expires_at` DATETIME(3) NOT NULL,
    `used_at` DATETIME(3) NULL,
    `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),

    UNIQUE INDEX `uq_password_reset_token_hash`(`token_hash`),
    INDEX `idx_password_reset_user`(`user_id`),
    PRIMARY KEY (`token_id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `permit_sequences` (
    `municipality_code` CHAR(1) NOT NULL,
    `permit_year` SMALLINT UNSIGNED NOT NULL,
    `last_sequence` INTEGER UNSIGNED NOT NULL DEFAULT 0,

    PRIMARY KEY (`municipality_code`, `permit_year`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `permits` (
    `permit_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `permit_num` VARCHAR(12) NULL,
    `municipality_code` CHAR(1) NOT NULL,
    `permit_year` SMALLINT UNSIGNED NOT NULL,
    `sequence_num` INTEGER UNSIGNED NULL,
    `status` ENUM('Pending', 'Approved', 'Rejected', 'Expired') NOT NULL DEFAULT 'Pending',
    `reg_type` ENUM('New', 'Renewal') NOT NULL,
    `user_id` BIGINT UNSIGNED NOT NULL,
    `lname` VARCHAR(100) NOT NULL,
    `fname` VARCHAR(100) NOT NULL,
    `mname` VARCHAR(100) NULL,
    `dob` DATE NOT NULL,
    `gender` ENUM('Male', 'Female', 'Other') NOT NULL,
    `mobile` VARCHAR(11) NOT NULL,
    `applicant_municipality_code` CHAR(1) NOT NULL,
    `applicant_barangay_id` INTEGER UNSIGNED NOT NULL,
    `religion` VARCHAR(100) NULL,
    `nationality` VARCHAR(50) NOT NULL DEFAULT 'Filipino',
    `contact_person` VARCHAR(255) NOT NULL,
    `contact_relationship` VARCHAR(100) NOT NULL,
    `contact_mobile` VARCHAR(11) NOT NULL,
    `vessel_type` VARCHAR(100) NOT NULL,
    `vessel_use` VARCHAR(100) NOT NULL,
    `vessel_material` VARCHAR(100) NOT NULL,
    `fishing_gear` VARCHAR(255) NULL,
    `vessel_length_m` DECIMAL(6, 2) NULL,
    `vessel_breadth_m` DECIMAL(6, 2) NULL,
    `gross_tonnage` DECIMAL(8, 2) NULL,
    `net_tonnage` DECIMAL(8, 2) NULL,
    `horsepower` DECIMAL(8, 2) NULL,
    `speed_knots` DECIMAL(6, 2) NULL,
    `engine_make` VARCHAR(100) NOT NULL DEFAULT 'NONE',
    `serial_num` VARCHAR(100) NOT NULL DEFAULT 'N/A',
    `current_reg_date` DATE NULL,
    `current_reg_expiry` DATE NULL,
    `current_reg_issued_at` VARCHAR(255) NULL,
    `coastguard_num` VARCHAR(100) NULL,
    `applied_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `approved_at` DATETIME(3) NULL,
    `id_card_status` ENUM('Unreleased', 'Released') NOT NULL DEFAULT 'Unreleased',
    `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    `updated_at` DATETIME(6) NOT NULL,

    UNIQUE INDEX `uq_permits_permit_num`(`permit_num`),
    INDEX `idx_permits_user`(`user_id`),
    INDEX `idx_permits_status`(`status`),
    INDEX `idx_permits_municipality_year`(`municipality_code`, `permit_year`),
    PRIMARY KEY (`permit_id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `violation_categories` (
    `vcat_id` INTEGER UNSIGNED NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(255) NOT NULL,
    `details` TEXT NULL,
    `penalty_amount` DECIMAL(10, 2) NULL,
    `penalty_details` VARCHAR(255) NULL,

    PRIMARY KEY (`vcat_id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `violations` (
    `v_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `vcat_id` INTEGER UNSIGNED NOT NULL,
    `permit_id` BIGINT UNSIGNED NULL,
    `respondent_name` VARCHAR(255) NULL,
    `respondent_address` VARCHAR(255) NULL,
    `violation_date` DATE NOT NULL,
    `details` TEXT NULL,
    `status` ENUM('Pending', 'Settled') NOT NULL DEFAULT 'Pending',
    `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    `updated_at` DATETIME(6) NOT NULL,

    INDEX `idx_violations_permit`(`permit_id`),
    INDEX `idx_violations_vcat`(`vcat_id`),
    INDEX `idx_violations_status`(`status`),
    PRIMARY KEY (`v_id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `payments` (
    `payment_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `v_id` BIGINT UNSIGNED NOT NULL,
    `amount` DECIMAL(10, 2) NOT NULL,
    `payment_date` DATE NOT NULL,
    `payor` VARCHAR(255) NOT NULL,
    `receipt_num` VARCHAR(50) NOT NULL,
    `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),

    UNIQUE INDEX `uq_payments_receipt_num`(`receipt_num`),
    INDEX `idx_payments_violation`(`v_id`),
    PRIMARY KEY (`payment_id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `species` (
    `sp_id` INTEGER UNSIGNED NOT NULL AUTO_INCREMENT,
    `eng_name` VARCHAR(255) NOT NULL,
    `local_name` VARCHAR(255) NULL,
    `scientific_name` VARCHAR(150) NOT NULL,
    `category` VARCHAR(50) NOT NULL,
    `searca_1997_ref` VARCHAR(50) NULL,
    `villamor_2006_ref` VARCHAR(50) NULL,
    `mbcfi_2011_ref` VARCHAR(50) NULL,
    `photo_credit` VARCHAR(100) NULL,
    `conservation_status` VARCHAR(100) NULL,
    `residency_status` ENUM('Resident', 'Migrant') NULL,
    `image` VARCHAR(255) NULL,
    `is_location_sensitive` BOOLEAN NOT NULL DEFAULT false,
    `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    `updated_at` DATETIME(6) NOT NULL,

    UNIQUE INDEX `uq_species_scientific_name`(`scientific_name`),
    PRIMARY KEY (`sp_id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `sightings` (
    `sighting_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `sighting_date` DATE NOT NULL,
    `respondent` VARCHAR(255) NOT NULL,
    `sp_id` INTEGER UNSIGNED NOT NULL,
    `quantity` INTEGER UNSIGNED NOT NULL DEFAULT 1,
    `place` VARCHAR(255) NOT NULL,
    `latitude` DECIMAL(9, 6) NULL,
    `longitude` DECIMAL(9, 6) NULL,
    `municipality_code` CHAR(1) NOT NULL,
    `barangay_id` INTEGER UNSIGNED NOT NULL,
    `note` VARCHAR(500) NULL,
    `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),

    INDEX `idx_sightings_species`(`sp_id`),
    INDEX `idx_sightings_date`(`sighting_date`),
    INDEX `idx_sightings_species_date`(`sp_id`, `sighting_date`),
    INDEX `idx_sightings_municipality`(`municipality_code`),
    INDEX `idx_sightings_map`(`latitude`, `longitude`, `sighting_date`),
    PRIMARY KEY (`sighting_id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `messages` (
    `mess_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(255) NOT NULL,
    `email` VARCHAR(255) NOT NULL,
    `message` TEXT NOT NULL,
    `status` ENUM('Unread', 'Read') NOT NULL DEFAULT 'Unread',
    `created_at` TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),

    INDEX `idx_messages_status`(`status`),
    PRIMARY KEY (`mess_id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `replies` (
    `reply_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `mess_id` BIGINT UNSIGNED NOT NULL,
    `reply` TEXT NOT NULL,
    `status` ENUM('Unread', 'Read') NOT NULL DEFAULT 'Unread',
    `created_at` TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),

    INDEX `idx_replies_message`(`mess_id`),
    PRIMARY KEY (`reply_id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `notifications` (
    `notification_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `recipient_type` ENUM('Admin', 'Staff', 'User') NOT NULL,
    `user_id` BIGINT UNSIGNED NULL,
    `permit_id` BIGINT UNSIGNED NULL,
    `description` VARCHAR(255) NOT NULL,
    `status` ENUM('Pending', 'Read') NOT NULL DEFAULT 'Pending',
    `created_at` DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),

    INDEX `idx_notifications_user`(`user_id`),
    INDEX `idx_notifications_permit`(`permit_id`),
    INDEX `idx_notifications_recipient_status`(`recipient_type`, `status`),
    PRIMARY KEY (`notification_id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- AddForeignKey
ALTER TABLE `barangays` ADD CONSTRAINT `barangays_municipality_code_fkey` FOREIGN KEY (`municipality_code`) REFERENCES `municipalities`(`code`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `users` ADD CONSTRAINT `users_municipality_code_fkey` FOREIGN KEY (`municipality_code`) REFERENCES `municipalities`(`code`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `users` ADD CONSTRAINT `users_barangay_id_fkey` FOREIGN KEY (`barangay_id`) REFERENCES `barangays`(`barangay_id`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `password_reset_tokens` ADD CONSTRAINT `password_reset_tokens_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `permit_sequences` ADD CONSTRAINT `permit_sequences_municipality_code_fkey` FOREIGN KEY (`municipality_code`) REFERENCES `municipalities`(`code`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `permits` ADD CONSTRAINT `permits_municipality_code_fkey` FOREIGN KEY (`municipality_code`) REFERENCES `municipalities`(`code`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `permits` ADD CONSTRAINT `permits_applicant_municipality_code_fkey` FOREIGN KEY (`applicant_municipality_code`) REFERENCES `municipalities`(`code`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `permits` ADD CONSTRAINT `permits_applicant_barangay_id_fkey` FOREIGN KEY (`applicant_barangay_id`) REFERENCES `barangays`(`barangay_id`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `permits` ADD CONSTRAINT `permits_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `violations` ADD CONSTRAINT `violations_vcat_id_fkey` FOREIGN KEY (`vcat_id`) REFERENCES `violation_categories`(`vcat_id`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `violations` ADD CONSTRAINT `violations_permit_id_fkey` FOREIGN KEY (`permit_id`) REFERENCES `permits`(`permit_id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `payments` ADD CONSTRAINT `payments_v_id_fkey` FOREIGN KEY (`v_id`) REFERENCES `violations`(`v_id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `sightings` ADD CONSTRAINT `sightings_sp_id_fkey` FOREIGN KEY (`sp_id`) REFERENCES `species`(`sp_id`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `sightings` ADD CONSTRAINT `sightings_municipality_code_fkey` FOREIGN KEY (`municipality_code`) REFERENCES `municipalities`(`code`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `sightings` ADD CONSTRAINT `sightings_barangay_id_fkey` FOREIGN KEY (`barangay_id`) REFERENCES `barangays`(`barangay_id`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `replies` ADD CONSTRAINT `replies_mess_id_fkey` FOREIGN KEY (`mess_id`) REFERENCES `messages`(`mess_id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `notifications` ADD CONSTRAINT `notifications_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `notifications` ADD CONSTRAINT `notifications_permit_id_fkey` FOREIGN KEY (`permit_id`) REFERENCES `permits`(`permit_id`) ON DELETE CASCADE ON UPDATE CASCADE;


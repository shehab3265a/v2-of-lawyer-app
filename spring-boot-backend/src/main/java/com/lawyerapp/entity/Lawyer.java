package com.lawyerapp.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "lawyers")
public class Lawyer {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true)
    private String uid;

    @Column(name = "full_name", nullable = false)
    private String fullName;

    @Column(nullable = false, unique = true)
    private String email;

    @Column(name = "password_hash")
    private String passwordHash;

    @Column(nullable = false)
    private String phone = "";

    @Column(name = "office_name")
    private String officeName;

    @Column
    private String address;

    @Column(name = "appointment_alerts", nullable = false)
    private boolean appointmentAlerts = true;

    @Column(name = "case_alerts", nullable = false)
    private boolean caseAlerts = true;

    @Column(name = "reminder_days_ahead", nullable = false)
    private int reminderDaysAhead = 14;

    @Column(nullable = false)
    private boolean seeded = false;

    @Column(name = "created_at")
    private Instant createdAt = Instant.now();

    @Column(name = "updated_at")
    private Instant updatedAt = Instant.now();

    public Long getId() { return id; }
    public String getUid() { return uid; }
    public void setUid(String uid) { this.uid = uid; }
    public String getFullName() { return fullName; }
    public void setFullName(String fullName) { this.fullName = fullName; }
    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }
    public String getPasswordHash() { return passwordHash; }
    public void setPasswordHash(String passwordHash) { this.passwordHash = passwordHash; }
    public String getPhone() { return phone; }
    public void setPhone(String phone) { this.phone = phone; }
    public String getOfficeName() { return officeName; }
    public void setOfficeName(String officeName) { this.officeName = officeName; }
    public String getAddress() { return address; }
    public void setAddress(String address) { this.address = address; }
    public boolean isAppointmentAlerts() { return appointmentAlerts; }
    public void setAppointmentAlerts(boolean appointmentAlerts) { this.appointmentAlerts = appointmentAlerts; }
    public boolean isCaseAlerts() { return caseAlerts; }
    public void setCaseAlerts(boolean caseAlerts) { this.caseAlerts = caseAlerts; }
    public int getReminderDaysAhead() { return reminderDaysAhead; }
    public void setReminderDaysAhead(int reminderDaysAhead) { this.reminderDaysAhead = reminderDaysAhead; }
    public boolean isSeeded() { return seeded; }
    public void setSeeded(boolean seeded) { this.seeded = seeded; }
    public Instant getCreatedAt() { return createdAt; }
    public Instant getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(Instant updatedAt) { this.updatedAt = updatedAt; }
}

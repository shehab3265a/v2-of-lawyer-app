package com.lawyerapp.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(
    name = "notification_reads",
    uniqueConstraints = @UniqueConstraint(
        name = "notification_reads_lawyer_key_idx",
        columnNames = {"lawyer_id", "alert_key"}
    )
)
public class NotificationRead {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "lawyer_id", nullable = false)
    private Long lawyerId;

    @Column(name = "alert_key", nullable = false)
    private String alertKey;

    @Column(name = "read_at")
    private Instant readAt = Instant.now();

    public Long getId() { return id; }
    public Long getLawyerId() { return lawyerId; }
    public void setLawyerId(Long lawyerId) { this.lawyerId = lawyerId; }
    public String getAlertKey() { return alertKey; }
    public void setAlertKey(String alertKey) { this.alertKey = alertKey; }
    public Instant getReadAt() { return readAt; }
}

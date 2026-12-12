package com.lawyerapp.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "cases")
public class LegalCase {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "lawyer_id", nullable = false)
    private Long lawyerId;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "client_id", nullable = false)
    private LegalClient client;

    @Column(name = "case_number", nullable = false)
    private String caseNumber;

    @Column(nullable = false)
    private String title;

    @Column(name = "court_name", nullable = false)
    private String courtName = "";

    @Column(name = "case_type")
    private String caseType;

    @Column(nullable = false)
    private String status = "OPEN";

    @Column(name = "start_date")
    private String startDate;

    @Column(name = "next_hearing_date")
    private String nextHearingDate;

    @Column(nullable = false)
    private String notes = "";

    @Column(nullable = false)
    private String description = "";

    @Column(name = "created_at")
    private Instant createdAt = Instant.now();

    public Long getId() { return id; }
    public Long getLawyerId() { return lawyerId; }
    public void setLawyerId(Long lawyerId) { this.lawyerId = lawyerId; }
    public LegalClient getClient() { return client; }
    public void setClient(LegalClient client) { this.client = client; }
    public String getCaseNumber() { return caseNumber; }
    public void setCaseNumber(String caseNumber) { this.caseNumber = caseNumber; }
    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title; }
    public String getCourtName() { return courtName; }
    public void setCourtName(String courtName) { this.courtName = courtName; }
    public String getCaseType() { return caseType; }
    public void setCaseType(String caseType) { this.caseType = caseType; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getStartDate() { return startDate; }
    public void setStartDate(String startDate) { this.startDate = startDate; }
    public String getNextHearingDate() { return nextHearingDate; }
    public void setNextHearingDate(String nextHearingDate) { this.nextHearingDate = nextHearingDate; }
    public String getNotes() { return notes; }
    public void setNotes(String notes) { this.notes = notes; }
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    public Instant getCreatedAt() { return createdAt; }
}

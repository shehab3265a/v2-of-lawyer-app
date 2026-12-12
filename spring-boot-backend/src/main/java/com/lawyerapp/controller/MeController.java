package com.lawyerapp.controller;

import com.lawyerapp.entity.Lawyer;
import com.lawyerapp.repository.LawyerRepository;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.util.Map;

@RestController
@RequestMapping("/api/me")
public class MeController {
    private final LawyerRepository lawyerRepository;

    public MeController(LawyerRepository lawyerRepository) {
        this.lawyerRepository = lawyerRepository;
    }

    @GetMapping
    public Map<String, Object> getMe(@AuthenticationPrincipal Lawyer lawyer) {
        return DtoMapper.lawyer(lawyer);
    }

    @PutMapping
    public Map<String, Object> updateMe(
        @AuthenticationPrincipal Lawyer lawyer,
        @RequestBody Map<String, Object> body
    ) {
        if (body.containsKey("fullName")) {
            String fullName = body.get("fullName") instanceof String s ? s.trim() : "";
            if (fullName.isEmpty()) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "must not be blank");
            }
            lawyer.setFullName(fullName);
        }
        if (body.get("phone") instanceof String phone) {
            lawyer.setPhone(phone.trim());
        }
        if (body.containsKey("officeName")) {
            Object raw = body.get("officeName");
            lawyer.setOfficeName(raw instanceof String s && !s.trim().isEmpty() ? s.trim() : null);
        }
        if (body.containsKey("address")) {
            Object raw = body.get("address");
            lawyer.setAddress(raw instanceof String s && !s.trim().isEmpty() ? s.trim() : null);
        }
        if (body.get("appointmentAlerts") instanceof Boolean b) {
            lawyer.setAppointmentAlerts(b);
        }
        if (body.get("caseAlerts") instanceof Boolean b) {
            lawyer.setCaseAlerts(b);
        }
        if (body.get("reminderDaysAhead") instanceof Number n) {
            int days = Math.min(30, Math.max(1, n.intValue()));
            lawyer.setReminderDaysAhead(days);
        }
        lawyer.setUpdatedAt(Instant.now());
        return DtoMapper.lawyer(lawyerRepository.save(lawyer));
    }
}

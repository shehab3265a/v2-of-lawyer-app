package com.lawyerapp.controller;

import com.lawyerapp.entity.Appointment;
import com.lawyerapp.entity.Lawyer;
import com.lawyerapp.entity.LegalCase;
import com.lawyerapp.repository.AppointmentRepository;
import com.lawyerapp.repository.CaseRepository;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/appointments")
public class AppointmentController {
    private final AppointmentRepository appointmentRepository;
    private final CaseRepository caseRepository;

    public AppointmentController(
        AppointmentRepository appointmentRepository,
        CaseRepository caseRepository
    ) {
        this.appointmentRepository = appointmentRepository;
        this.caseRepository = caseRepository;
    }

    @GetMapping
    public List<Map<String, Object>> list(@AuthenticationPrincipal Lawyer lawyer) {
        return appointmentRepository.findByLawyerIdOrderByIdAsc(lawyer.getId())
            .stream()
            .map(DtoMapper::appointment)
            .toList();
    }

    @GetMapping("/{id}")
    public Map<String, Object> getOne(@AuthenticationPrincipal Lawyer lawyer, @PathVariable Long id) {
        Appointment a = appointmentRepository.findByIdAndLawyerId(id, lawyer.getId())
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Appointment not found"));
        return DtoMapper.appointment(a);
    }

    @PostMapping
    public ResponseEntity<Map<String, Object>> create(
        @AuthenticationPrincipal Lawyer lawyer,
        @RequestParam(required = false) Long caseId,
        @RequestBody Map<String, Object> body
    ) {
        String description = body.get("description") instanceof String s ? s.trim() : "";
        if (description.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "must not be blank");
        }

        LegalCase lc = resolveOptionalCase(lawyer.getId(), caseId, body);
        Appointment a = new Appointment();
        a.setLawyerId(lawyer.getId());
        a.setLegalCase(lc);
        a.setDescription(description);
        a.setAppointmentDate(
            body.get("appointmentDate") instanceof String s && !s.trim().isEmpty()
                ? s.trim()
                : LocalDate.now().plusDays(1).toString()
        );
        a.setAppointmentTime(
            body.get("appointmentTime") instanceof String s && !s.trim().isEmpty()
                ? s.trim()
                : "10:00"
        );
        a.setLocation(body.get("location") instanceof String s && !s.trim().isEmpty() ? s.trim() : null);
        a.setStatus(body.get("status") instanceof String s && !s.trim().isEmpty() ? s.trim() : "SCHEDULED");
        return ResponseEntity.status(HttpStatus.CREATED).body(DtoMapper.appointment(appointmentRepository.save(a)));
    }

    @PutMapping("/{id}")
    public Map<String, Object> update(
        @AuthenticationPrincipal Lawyer lawyer,
        @PathVariable Long id,
        @RequestParam(required = false) Long caseId,
        @RequestBody Map<String, Object> body
    ) {
        Appointment a = appointmentRepository.findByIdAndLawyerId(id, lawyer.getId())
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Appointment not found"));

        String description = body.get("description") instanceof String s ? s.trim() : "";
        if (description.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "must not be blank");
        }

        if (caseId != null || body.containsKey("caseId")) {
            a.setLegalCase(resolveOptionalCase(lawyer.getId(), caseId, body));
        }

        a.setDescription(description);
        if (body.get("appointmentDate") instanceof String s && !s.trim().isEmpty()) {
            a.setAppointmentDate(s.trim());
        }
        if (body.get("appointmentTime") instanceof String s && !s.trim().isEmpty()) {
            a.setAppointmentTime(s.trim());
        }
        a.setLocation(body.get("location") instanceof String s && !s.trim().isEmpty() ? s.trim() : null);
        if (body.get("status") instanceof String s && !s.trim().isEmpty()) {
            a.setStatus(s.trim());
        }
        return DtoMapper.appointment(appointmentRepository.save(a));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@AuthenticationPrincipal Lawyer lawyer, @PathVariable Long id) {
        Appointment a = appointmentRepository.findByIdAndLawyerId(id, lawyer.getId())
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Appointment not found"));
        appointmentRepository.delete(a);
        return ResponseEntity.noContent().build();
    }

    private LegalCase resolveOptionalCase(Long lawyerId, Long queryCaseId, Map<String, Object> body) {
        Long resolvedId = queryCaseId;
        if (resolvedId == null && body.get("caseId") instanceof Number n) {
            resolvedId = n.longValue();
        }
        if (resolvedId == null) return null;
        return caseRepository.findByIdAndLawyerId(resolvedId, lawyerId)
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Case not found"));
    }
}

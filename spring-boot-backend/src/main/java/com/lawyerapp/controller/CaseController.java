package com.lawyerapp.controller;

import com.lawyerapp.entity.Lawyer;
import com.lawyerapp.entity.LegalCase;
import com.lawyerapp.entity.LegalClient;
import com.lawyerapp.repository.AppointmentRepository;
import com.lawyerapp.repository.CaseRepository;
import com.lawyerapp.repository.ClientRepository;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/cases")
public class CaseController {
    private final CaseRepository caseRepository;
    private final ClientRepository clientRepository;
    private final AppointmentRepository appointmentRepository;

    public CaseController(
        CaseRepository caseRepository,
        ClientRepository clientRepository,
        AppointmentRepository appointmentRepository
    ) {
        this.caseRepository = caseRepository;
        this.clientRepository = clientRepository;
        this.appointmentRepository = appointmentRepository;
    }

    @GetMapping
    public List<Map<String, Object>> list(@AuthenticationPrincipal Lawyer lawyer) {
        return caseRepository.findByLawyerIdOrderByIdAsc(lawyer.getId())
            .stream()
            .map(DtoMapper::legalCase)
            .toList();
    }

    @GetMapping("/{id}")
    public Map<String, Object> getOne(@AuthenticationPrincipal Lawyer lawyer, @PathVariable Long id) {
        LegalCase lc = caseRepository.findByIdAndLawyerId(id, lawyer.getId())
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Case not found"));
        return DtoMapper.legalCase(lc);
    }

    @PostMapping
    public ResponseEntity<Map<String, Object>> create(
        @AuthenticationPrincipal Lawyer lawyer,
        @RequestParam(required = false) Long clientId,
        @RequestBody Map<String, Object> body
    ) {
        Long resolvedClientId = resolveClientId(clientId, body);
        LegalClient client = clientRepository.findByIdAndLawyerId(resolvedClientId, lawyer.getId())
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Client not found"));

        String caseNumber = body.get("caseNumber") instanceof String s ? s.trim() : "";
        String title = body.get("title") instanceof String s ? s.trim() : "";
        if (caseNumber.isEmpty() || title.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "must not be blank");
        }
        if (caseRepository.existsByLawyerIdAndCaseNumberIgnoreCase(lawyer.getId(), caseNumber)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Case number already exists");
        }

        LegalCase lc = new LegalCase();
        lc.setLawyerId(lawyer.getId());
        lc.setClient(client);
        applyBody(lc, body, caseNumber, title);
        return ResponseEntity.status(HttpStatus.CREATED).body(DtoMapper.legalCase(caseRepository.save(lc)));
    }

    @PutMapping("/{id}")
    public Map<String, Object> update(
        @AuthenticationPrincipal Lawyer lawyer,
        @PathVariable Long id,
        @RequestParam(required = false) Long clientId,
        @RequestBody Map<String, Object> body
    ) {
        LegalCase lc = caseRepository.findByIdAndLawyerId(id, lawyer.getId())
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Case not found"));

        Long resolvedClientId = resolveClientId(clientId, body);
        LegalClient client = clientRepository.findByIdAndLawyerId(resolvedClientId, lawyer.getId())
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Client not found"));

        String caseNumber = body.get("caseNumber") instanceof String s ? s.trim() : "";
        String title = body.get("title") instanceof String s ? s.trim() : "";
        if (caseNumber.isEmpty() || title.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "must not be blank");
        }
        if (caseRepository.existsByLawyerIdAndCaseNumberIgnoreCaseAndIdNot(lawyer.getId(), caseNumber, id)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Case number already exists");
        }

        lc.setClient(client);
        applyBody(lc, body, caseNumber, title);
        return DtoMapper.legalCase(caseRepository.save(lc));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@AuthenticationPrincipal Lawyer lawyer, @PathVariable Long id) {
        LegalCase lc = caseRepository.findByIdAndLawyerId(id, lawyer.getId())
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Case not found"));
        if (appointmentRepository.existsByLawyerIdAndLegalCaseId(lawyer.getId(), id)) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Operation not allowed: the record is linked to other data"
            );
        }
        caseRepository.delete(lc);
        return ResponseEntity.noContent().build();
    }

    private Long resolveClientId(Long queryClientId, Map<String, Object> body) {
        if (queryClientId != null) return queryClientId;
        if (body.get("clientId") instanceof Number n) return n.longValue();
        throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Invalid clientId");
    }

    private void applyBody(LegalCase lc, Map<String, Object> body, String caseNumber, String title) {
        lc.setCaseNumber(caseNumber);
        lc.setTitle(title);
        lc.setCourtName(body.get("courtName") instanceof String s ? s.trim() : "");
        lc.setCaseType(body.get("caseType") instanceof String s && !s.trim().isEmpty() ? s.trim() : null);
        lc.setStatus(body.get("status") instanceof String s && !s.trim().isEmpty() ? s.trim() : "OPEN");
        lc.setStartDate(body.get("startDate") instanceof String s && !s.trim().isEmpty() ? s.trim() : null);
        lc.setNextHearingDate(body.get("nextHearingDate") instanceof String s && !s.trim().isEmpty() ? s.trim() : null);
        lc.setNotes(body.get("notes") instanceof String s ? s.trim() : "");
        lc.setDescription(body.get("description") instanceof String s ? s.trim() : "");
    }
}

package com.lawyerapp.controller;

import com.lawyerapp.entity.Lawyer;
import com.lawyerapp.entity.LegalClient;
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
@RequestMapping("/api/clients")
public class ClientController {
    private final ClientRepository clientRepository;
    private final CaseRepository caseRepository;

    public ClientController(ClientRepository clientRepository, CaseRepository caseRepository) {
        this.clientRepository = clientRepository;
        this.caseRepository = caseRepository;
    }

    @GetMapping
    public List<Map<String, Object>> list(@AuthenticationPrincipal Lawyer lawyer) {
        return clientRepository.findByLawyerIdOrderByIdAsc(lawyer.getId())
            .stream()
            .map(DtoMapper::client)
            .toList();
    }

    @GetMapping("/{id}")
    public Map<String, Object> getOne(@AuthenticationPrincipal Lawyer lawyer, @PathVariable Long id) {
        LegalClient client = clientRepository.findByIdAndLawyerId(id, lawyer.getId())
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Client not found"));
        return DtoMapper.client(client);
    }

    @PostMapping
    public ResponseEntity<Map<String, Object>> create(
        @AuthenticationPrincipal Lawyer lawyer,
        @RequestBody Map<String, Object> body
    ) {
        String fullName = body.get("fullName") instanceof String s ? s.trim() : "";
        if (fullName.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "must not be blank");
        }
        LegalClient c = new LegalClient();
        c.setLawyerId(lawyer.getId());
        applyBody(c, body, fullName);
        return ResponseEntity.status(HttpStatus.CREATED).body(DtoMapper.client(clientRepository.save(c)));
    }

    @PutMapping("/{id}")
    public Map<String, Object> update(
        @AuthenticationPrincipal Lawyer lawyer,
        @PathVariable Long id,
        @RequestBody Map<String, Object> body
    ) {
        LegalClient c = clientRepository.findByIdAndLawyerId(id, lawyer.getId())
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Client not found"));
        String fullName = body.get("fullName") instanceof String s ? s.trim() : "";
        if (fullName.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "must not be blank");
        }
        applyBody(c, body, fullName);
        return DtoMapper.client(clientRepository.save(c));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@AuthenticationPrincipal Lawyer lawyer, @PathVariable Long id) {
        LegalClient c = clientRepository.findByIdAndLawyerId(id, lawyer.getId())
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Client not found"));
        if (caseRepository.existsByLawyerIdAndClientId(lawyer.getId(), id)) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Operation not allowed: the record is linked to other data"
            );
        }
        clientRepository.delete(c);
        return ResponseEntity.noContent().build();
    }

    private void applyBody(LegalClient c, Map<String, Object> body, String fullName) {
        c.setFullName(fullName);
        c.setPhone(body.get("phone") instanceof String s ? s.trim() : "");
        c.setEmail(body.get("email") instanceof String s ? s.trim() : "");
        c.setAddress(body.get("address") instanceof String s ? s.trim() : "");
        c.setNotes(body.get("notes") instanceof String s ? s : "");
    }
}

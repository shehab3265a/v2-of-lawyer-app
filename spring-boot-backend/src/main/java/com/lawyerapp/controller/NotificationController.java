package com.lawyerapp.controller;

import com.lawyerapp.entity.Lawyer;
import com.lawyerapp.entity.NotificationRead;
import com.lawyerapp.repository.NotificationReadRepository;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/notifications/reads")
public class NotificationController {
    private final NotificationReadRepository notificationReadRepository;

    public NotificationController(NotificationReadRepository notificationReadRepository) {
        this.notificationReadRepository = notificationReadRepository;
    }

    @GetMapping
    public Map<String, Object> listReads(@AuthenticationPrincipal Lawyer lawyer) {
        List<String> keys = notificationReadRepository.findByLawyerId(lawyer.getId())
            .stream()
            .map(NotificationRead::getAlertKey)
            .toList();
        return Map.of("keys", keys);
    }

    @PostMapping
    public Map<String, Object> markReads(
        @AuthenticationPrincipal Lawyer lawyer,
        @RequestBody Map<String, Object> body
    ) {
        if (body.get("keys") instanceof List<?> rawList) {
            for (Object item : rawList) {
                if (item instanceof String key && !key.isBlank()) {
                    String trimmed = key.trim();
                    if (!notificationReadRepository.existsByLawyerIdAndAlertKey(lawyer.getId(), trimmed)) {
                        NotificationRead nr = new NotificationRead();
                        nr.setLawyerId(lawyer.getId());
                        nr.setAlertKey(trimmed);
                        notificationReadRepository.save(nr);
                    }
                }
            }
        }
        return listReads(lawyer);
    }
}

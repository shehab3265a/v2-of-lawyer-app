package com.lawyerapp.repository;

import com.lawyerapp.entity.LegalCase;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface CaseRepository extends JpaRepository<LegalCase, Long> {
    List<LegalCase> findByLawyerIdOrderByIdAsc(Long lawyerId);
    Optional<LegalCase> findByIdAndLawyerId(Long id, Long lawyerId);
    boolean existsByLawyerIdAndCaseNumberIgnoreCase(Long lawyerId, String caseNumber);
    boolean existsByLawyerIdAndCaseNumberIgnoreCaseAndIdNot(Long lawyerId, String caseNumber, Long id);
    boolean existsByLawyerIdAndClientId(Long lawyerId, Long clientId);
}

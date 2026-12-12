package com.lawyerapp.controller;

import com.lawyerapp.config.DemoDataInitializer;
import com.lawyerapp.entity.Lawyer;
import com.lawyerapp.repository.LawyerRepository;
import com.lawyerapp.security.JwtService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.util.LinkedHashMap;
import java.util.Map;
import java.util.UUID;

@RestController
@RequestMapping("/api/auth")
public class AuthController {
    private final LawyerRepository lawyerRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final DemoDataInitializer demoDataInitializer;

    public AuthController(
        LawyerRepository lawyerRepository,
        PasswordEncoder passwordEncoder,
        JwtService jwtService,
        DemoDataInitializer demoDataInitializer
    ) {
        this.lawyerRepository = lawyerRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.demoDataInitializer = demoDataInitializer;
    }

    @PostMapping("/login")
    public Map<String, Object> login(@RequestBody Map<String, Object> body) {
        String email = body.get("email") instanceof String s ? s.trim().toLowerCase() : "";
        String password = body.get("password") instanceof String s ? s : "";

        Lawyer lawyer = lawyerRepository.findByEmailIgnoreCase(email)
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "البريد الإلكتروني أو كلمة المرور غير صحيحة"));

        if (lawyer.getPasswordHash() == null || !passwordEncoder.matches(password, lawyer.getPasswordHash())) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "البريد الإلكتروني أو كلمة المرور غير صحيحة");
        }

        String token = jwtService.generateToken(lawyer.getId(), lawyer.getUid(), lawyer.getEmail());
        Map<String, Object> res = new LinkedHashMap<>();
        res.put("token", token);
        res.put("lawyer", DtoMapper.lawyer(lawyer));
        return res;
    }

    @PostMapping("/register")
    @Transactional
    public ResponseEntity<Map<String, Object>> register(@RequestBody Map<String, Object> body) {
        String fullName = body.get("fullName") instanceof String s ? s.trim() : "";
        String email = body.get("email") instanceof String s ? s.trim().toLowerCase() : "";
        String password = body.get("password") instanceof String s ? s : "";
        String phone = body.get("phone") instanceof String s ? s.trim() : "";
        String officeName = body.get("officeName") instanceof String s && !s.trim().isEmpty()
            ? s.trim()
            : "مكتب المحاماة";

        if (fullName.isEmpty() || email.isEmpty() || password.length() < 6) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "يرجى إدخال الاسم والبريد وكلمة مرور من 6 أحرف على الأقل");
        }
        if (lawyerRepository.existsByEmailIgnoreCase(email)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "البريد الإلكتروني مسجل بالفعل");
        }

        Lawyer lawyer = new Lawyer();
        lawyer.setUid("local-" + UUID.randomUUID());
        lawyer.setFullName(fullName);
        lawyer.setEmail(email);
        lawyer.setPasswordHash(passwordEncoder.encode(password));
        lawyer.setPhone(phone);
        lawyer.setOfficeName(officeName);
        lawyer.setSeeded(false);
        lawyer = lawyerRepository.save(lawyer);
        demoDataInitializer.seedStarterData(lawyer);

        String token = jwtService.generateToken(lawyer.getId(), lawyer.getUid(), lawyer.getEmail());
        Map<String, Object> res = new LinkedHashMap<>();
        res.put("token", token);
        res.put("lawyer", DtoMapper.lawyer(lawyer));
        return ResponseEntity.status(HttpStatus.CREATED).body(res);
    }
}

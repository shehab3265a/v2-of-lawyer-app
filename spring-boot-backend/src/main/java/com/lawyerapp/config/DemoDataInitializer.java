package com.lawyerapp.config;

import com.lawyerapp.entity.Appointment;
import com.lawyerapp.entity.Lawyer;
import com.lawyerapp.entity.LegalCase;
import com.lawyerapp.entity.LegalClient;
import com.lawyerapp.repository.AppointmentRepository;
import com.lawyerapp.repository.CaseRepository;
import com.lawyerapp.repository.ClientRepository;
import com.lawyerapp.repository.LawyerRepository;
import org.springframework.boot.CommandLineRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;

@Component
public class DemoDataInitializer implements CommandLineRunner {
    private final LawyerRepository lawyerRepository;
    private final ClientRepository clientRepository;
    private final CaseRepository caseRepository;
    private final AppointmentRepository appointmentRepository;
    private final PasswordEncoder passwordEncoder;

    public DemoDataInitializer(
        LawyerRepository lawyerRepository,
        ClientRepository clientRepository,
        CaseRepository caseRepository,
        AppointmentRepository appointmentRepository,
        PasswordEncoder passwordEncoder
    ) {
        this.lawyerRepository = lawyerRepository;
        this.clientRepository = clientRepository;
        this.caseRepository = caseRepository;
        this.appointmentRepository = appointmentRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @Override
    @Transactional
    public void run(String... args) {
        Lawyer demo = lawyerRepository.findByEmailIgnoreCase("demo@lawyer-app.local").orElse(null);
        if (demo == null) {
            demo = new Lawyer();
            demo.setUid("demo-lawyer-001");
            demo.setFullName("أ. كريم عبد الرحمن");
            demo.setEmail("demo@lawyer-app.local");
            demo.setPasswordHash(passwordEncoder.encode("Test@12345"));
            demo.setPhone("01012345678");
            demo.setOfficeName("مكتب العدالة للمحاماة والاستشارات");
            demo.setAddress("القاهرة - وسط البلد - شارع قصر النيل");
            demo.setAppointmentAlerts(true);
            demo.setCaseAlerts(true);
            demo.setReminderDaysAhead(14);
            demo.setSeeded(false);
            demo = lawyerRepository.save(demo);
        }

        if (!demo.isSeeded() && clientRepository.countByLawyerId(demo.getId()) == 0) {
            seedStarterData(demo);
        }
    }

    public void seedStarterData(Lawyer lawyer) {
        LegalClient c1 = new LegalClient();
        c1.setLawyerId(lawyer.getId());
        c1.setFullName("خالد إبراهيم السيد");
        c1.setPhone("01098765432");
        c1.setEmail("khaled.ibrahim@example.com");
        c1.setAddress("القاهرة - مدينة نصر");
        c1.setNotes("عميل دائم في القضايا التجارية");
        c1 = clientRepository.save(c1);

        LegalClient c2 = new LegalClient();
        c2.setLawyerId(lawyer.getId());
        c2.setFullName("سارة محمد عبد الله");
        c2.setPhone("01123456789");
        c2.setEmail("sara.mohamed@example.com");
        c2.setAddress("الجيزة - المهندسين");
        c2 = clientRepository.save(c2);

        LegalClient c3 = new LegalClient();
        c3.setLawyerId(lawyer.getId());
        c3.setFullName("طارق حسن مصطفى");
        c3.setPhone("01234567890");
        c3.setEmail("tarek.hassan@example.com");
        c3.setAddress("الإسكندرية - سموحة");
        c3 = clientRepository.save(c3);

        LegalCase case1 = new LegalCase();
        case1.setLawyerId(lawyer.getId());
        case1.setClient(c1);
        case1.setCaseNumber("2026/104");
        case1.setTitle("دعوى تعويض عقد توريد");
        case1.setCourtName("محكمة القاهرة الاقتصادية");
        case1.setCaseType("تجاري");
        case1.setStatus("IN_PROGRESS");
        case1.setStartDate(LocalDate.now().minusDays(30).toString());
        case1.setNextHearingDate(LocalDate.now().plusDays(2).toString());
        case1.setNotes("تجهيز حافظة المستندات النهائية");
        case1.setDescription("مطالبة بتعويض مالي عن الإخلال ببنود عقد توريد بضائع");
        case1 = caseRepository.save(case1);

        LegalCase case2 = new LegalCase();
        case2.setLawyerId(lawyer.getId());
        case2.setClient(c2);
        case2.setCaseNumber("2026/218");
        case2.setTitle("نزاع ملكية عقارية");
        case2.setCourtName("محكمة الجيزة الابتدائية");
        case2.setCaseType("مدني");
        case2.setStatus("OPEN");
        case2.setStartDate(LocalDate.now().minusDays(10).toString());
        case2.setNextHearingDate(LocalDate.now().plusDays(7).toString());
        case2.setNotes("استخراج شهادة تصرفات عقارية");
        case2.setDescription("إثبات ملكية وحدة سكنية وفق العقود المسجلة");
        case2 = caseRepository.save(case2);

        LegalCase case3 = new LegalCase();
        case3.setLawyerId(lawyer.getId());
        case3.setClient(c3);
        case3.setCaseNumber("2025/890");
        case3.setTitle("استئناف حكم عمالي");
        case3.setCourtName("محكمة استئناف الإسكندرية");
        case3.setCaseType("عمالي");
        case3.setStatus("CLOSED");
        case3.setStartDate(LocalDate.now().minusDays(120).toString());
        case3.setNotes("صدر الحكم لصالح الموكل");
        case3.setDescription("استئناف تعويض إنهاء خدمة تعسفي");
        caseRepository.save(case3);

        Appointment a1 = new Appointment();
        a1.setLawyerId(lawyer.getId());
        a1.setLegalCase(case1);
        a1.setDescription("مراجعة مستندات دعوى التعويض مع الموكل");
        a1.setAppointmentDate(LocalDate.now().plusDays(1).toString());
        a1.setAppointmentTime("11:30");
        a1.setLocation("مقر المكتب");
        a1.setStatus("SCHEDULED");
        appointmentRepository.save(a1);

        Appointment a2 = new Appointment();
        a2.setLawyerId(lawyer.getId());
        a2.setLegalCase(case2);
        a2.setDescription("حضور جلسة تقديم المذكرات");
        a2.setAppointmentDate(LocalDate.now().plusDays(5).toString());
        a2.setAppointmentTime("09:30");
        a2.setLocation("محكمة الجيزة الابتدائية - قاعة 4");
        a2.setStatus("SCHEDULED");
        appointmentRepository.save(a2);

        lawyer.setSeeded(true);
        lawyerRepository.save(lawyer);
    }
}

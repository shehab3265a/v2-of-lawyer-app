package com.lawyerapp.controller;

import com.lawyerapp.entity.Appointment;
import com.lawyerapp.entity.Lawyer;
import com.lawyerapp.entity.LegalCase;
import com.lawyerapp.entity.LegalClient;

import java.util.LinkedHashMap;
import java.util.Map;

public final class DtoMapper {
    private DtoMapper() {}

    public static Map<String, Object> lawyer(Lawyer l) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", l.getId());
        m.put("uid", l.getUid());
        m.put("fullName", l.getFullName());
        m.put("email", l.getEmail());
        m.put("phone", l.getPhone());
        m.put("officeName", l.getOfficeName());
        m.put("address", l.getAddress());
        m.put("appointmentAlerts", l.isAppointmentAlerts());
        m.put("caseAlerts", l.isCaseAlerts());
        m.put("reminderDaysAhead", l.getReminderDaysAhead());
        return m;
    }

    public static Map<String, Object> client(LegalClient c) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", c.getId());
        m.put("fullName", c.getFullName());
        m.put("phone", c.getPhone());
        m.put("email", c.getEmail());
        m.put("address", c.getAddress());
        m.put("notes", c.getNotes());
        return m;
    }

    public static Map<String, Object> legalCase(LegalCase lc) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", lc.getId());
        m.put("caseNumber", lc.getCaseNumber());
        m.put("title", lc.getTitle());
        m.put("courtName", lc.getCourtName());
        m.put("caseType", lc.getCaseType());
        m.put("status", lc.getStatus());
        m.put("startDate", lc.getStartDate());
        m.put("nextHearingDate", lc.getNextHearingDate());
        m.put("notes", lc.getNotes());
        m.put("description", lc.getDescription());
        m.put("client", lc.getClient() != null ? client(lc.getClient()) : null);
        return m;
    }

    public static Map<String, Object> appointment(Appointment a) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", a.getId());
        m.put("description", a.getDescription());
        m.put("appointmentDate", a.getAppointmentDate());
        m.put("appointmentTime", a.getAppointmentTime());
        m.put("location", a.getLocation());
        m.put("status", a.getStatus());
        if (a.getLegalCase() != null) {
            Map<String, Object> c = new LinkedHashMap<>();
            c.put("id", a.getLegalCase().getId());
            c.put("caseNumber", a.getLegalCase().getCaseNumber());
            c.put("title", a.getLegalCase().getTitle());
            if (a.getLegalCase().getClient() != null) {
                Map<String, Object> cl = new LinkedHashMap<>();
                cl.put("id", a.getLegalCase().getClient().getId());
                cl.put("fullName", a.getLegalCase().getClient().getFullName());
                c.put("client", cl);
            }
            m.put("legalCase", c);
        } else {
            m.put("legalCase", null);
        }
        return m;
    }
}

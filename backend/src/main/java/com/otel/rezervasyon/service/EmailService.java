package com.otel.rezervasyon.service;

import com.otel.rezervasyon.entity.EpostaBildirim;
import com.otel.rezervasyon.repository.EpostaBildirimRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;

@Service
public class EmailService {
    private static final Logger log = LoggerFactory.getLogger(EmailService.class);

    private final EpostaBildirimRepository bildirimRepository;
    private final JavaMailSender mailSender;
    private final boolean mailEnabled;
    private final String fromAddress;

    public EmailService(
            EpostaBildirimRepository bildirimRepository,
            @Autowired(required = false) JavaMailSender mailSender,
            @Value("${app.mail.enabled:false}") boolean mailEnabled,
            @Value("${app.mail.from:bildirim@grandaurahotel.com}") String fromAddress) {
        this.bildirimRepository = bildirimRepository;
        this.mailSender = mailSender;
        this.mailEnabled = mailEnabled;
        this.fromAddress = fromAddress;
    }

    public void bildirimGonder(String alici, String konu, String icerik) {
        EpostaBildirim kayit = new EpostaBildirim();
        kayit.setAliciEposta(alici);
        kayit.setKonu(konu);
        kayit.setIcerik(icerik);
        kayit.setGonderimTarihi(LocalDateTime.now());

        if (mailEnabled && mailSender != null) {
            try {
                SimpleMailMessage msg = new SimpleMailMessage();
                msg.setFrom(fromAddress);
                msg.setTo(alici);
                msg.setSubject(konu);
                msg.setText(icerik);
                mailSender.send(msg);
                kayit.setDurum("GONDERILDI");
            } catch (Exception e) {
                log.warn("SMTP e-posta gonderilemedi ({}): {}", alici, e.getMessage());
                kayit.setDurum("HATA");
            }
        } else {
            // SMTP kapali oldugunda veritabani bildirim kutusuna kaydedilir (demo modu)
            kayit.setDurum("KAYDEDILDI");
        }
        bildirimRepository.save(kayit);
    }
}

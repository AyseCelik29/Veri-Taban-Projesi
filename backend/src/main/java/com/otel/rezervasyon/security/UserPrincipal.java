package com.otel.rezervasyon.security;

import com.otel.rezervasyon.entity.Kullanici;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.userdetails.UserDetails;

import java.util.Collection;
import java.util.List;

public class UserPrincipal implements UserDetails {
    private final Kullanici kullanici;

    public UserPrincipal(Kullanici kullanici) {
        this.kullanici = kullanici;
    }

    public Kullanici getKullanici() { return kullanici; }
    public Integer getKullaniciId() { return kullanici.getKullaniciId(); }
    public String getRol() { return kullanici.getRol(); }

    @Override
    public Collection<? extends GrantedAuthority> getAuthorities() {
        return List.of(new SimpleGrantedAuthority("ROLE_" + kullanici.getRol()));
    }

    @Override
    public String getPassword() { return kullanici.getSifreHash(); }

    @Override
    public String getUsername() { return kullanici.getEPosta(); }

    @Override
    public boolean isEnabled() { return Boolean.TRUE.equals(kullanici.getAktif()); }
}

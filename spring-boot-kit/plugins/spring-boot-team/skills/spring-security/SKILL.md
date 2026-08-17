---
name: spring-security
description: Use when designing or reviewing authentication, authorization, password storage, JWT/OAuth2, method security, CORS/CSRF, or secret handling for a Spring Security application. Encodes OWASP-aligned defaults the team must not deviate from silently.
---

# Spring Security

Security idioms for the team. Every claim here traces to Spring Security reference docs or the OWASP ASVS / Cheat Sheet Series (`docs.spring.io`, `owasp.org`); see `spring-boot-team:authoritative-references`.

## Password storage

- **Never store plaintext or reversibly-encrypted passwords.** Hash with an adaptive, salted algorithm.
- Use `BCryptPasswordEncoder` (or `DelegatingPasswordEncoder` for upgradeable hashes). BCrypt salts automatically and is deliberately slow. Argon2 is also acceptable per OWASP.
- Expose it as a bean and inject it — never `new` it inline in scattered places.

```java
@Bean
PasswordEncoder passwordEncoder() {
    return new BCryptPasswordEncoder();
}

// registration
user.setPasswordHash(passwordEncoder.encode(request.password()));

// authentication (constant-time compare; never decode)
if (!passwordEncoder.matches(raw, user.getPasswordHash())) { /* reject */ }
```

The raw password is never logged, never returned in a DTO, and never persisted.

## Authentication and authorization

- Configure a `SecurityFilterChain` bean (component-based config; the deprecated `WebSecurityConfigurerAdapter` is gone in Spring Security 6).
- Deny by default: require authentication for everything, then open specific public routes.

```java
@Bean
SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
    http
        .authorizeHttpRequests(auth -> auth
            .requestMatchers("/api/auth/register", "/api/auth/login").permitAll()
            .anyRequest().authenticated())
        .oauth2ResourceServer(oauth -> oauth.jwt(Customizer.withDefaults()));
    return http.build();
}
```

## JWT / OAuth2 resource server

- For stateless APIs, validate bearer tokens with `spring-boot-starter-oauth2-resource-server` (`.oauth2ResourceServer().jwt()`). Prefer delegating issuance to an identity provider over hand-rolling JWT signing/verification.
- Configure the issuer/JWK set URI via properties (`spring.security.oauth2.resourceserver.jwt.issuer-uri`), not in code.
- If you must self-issue, use asymmetric keys (RS256/ES256), short expirations, and validate `iss`/`aud`/`exp`. Document the choice in an ADR.

## Method security

Enable annotation-based authorization for service-layer rules:

```java
@EnableMethodSecurity
class MethodSecurityConfig {}

@PreAuthorize("hasRole('ADMIN')")
public void deleteUser(Long id) { ... }

@PreAuthorize("#userId == authentication.name or hasRole('ADMIN')")
public UserResponse getProfile(String userId) { ... }
```

`@PreAuthorize` runs before the method; use it for coarse and expression-based checks. Keep authorization decisions declarative, not buried in `if` branches.

## CORS and CSRF

- **CORS**: configure explicit allowed origins/methods via a `CorsConfigurationSource` bean; never reflect the request origin or use `*` with credentials.
- **CSRF**: enabled by default and appropriate for **cookie/session** browser apps — leave it on there. For a **stateless token-based API** (no session cookies), CSRF protection is commonly disabled because there is no ambient credential to forge — document that decision. Do not disable CSRF reflexively on a session-based app.

## Secret handling

- Secrets (DB passwords, signing keys, client secrets) come from **environment variables or a secrets manager**, injected via `application.yml` placeholders — never committed to source.
  ```yaml
  spring:
    datasource:
      password: ${DB_PASSWORD}
  ```
- No secret literal in Java, YAML, or tests. A hardcoded secret is a Critical finding for the Auditor.

## Checklist

- [ ] Passwords hashed with BCrypt/Argon2 via an injected encoder; no plaintext, never logged or returned.
- [ ] `SecurityFilterChain` bean; deny-by-default with explicit public routes.
- [ ] Token validation via resource-server `jwt()`; issuer configured in properties.
- [ ] Service-layer authorization uses `@PreAuthorize` with `@EnableMethodSecurity`.
- [ ] CORS origins are explicit; CSRF posture matches the app type and is documented.
- [ ] Every secret comes from env/secrets manager; none in source or tests.

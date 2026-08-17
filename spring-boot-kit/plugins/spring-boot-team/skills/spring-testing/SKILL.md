---
name: spring-testing
description: Use when writing or reviewing tests for a Spring Boot app, or when following TDD. Covers red-green-refactor, JUnit 5 + AssertJ + Mockito, slice tests (@WebMvcTest, @DataJpaTest), @SpringBootTest with Testcontainers, and test-naming/assertion discipline.
---

# Spring testing

Testing idioms for the team. Ground claims in the Spring Boot testing reference, JUnit 5, AssertJ, and Testcontainers docs; see `spring-boot-team:authoritative-references`.

## TDD: red-green-refactor

The Implementer writes tests **before** production code, one behavior at a time:

1. **Red** — write the smallest failing test for the next behavior. Run `./mvnw test`; confirm it fails for the right reason.
2. **Green** — write the minimum code to pass. Run again; confirm green.
3. **Refactor** — clean up names/structure with tests still green.

Never write production code that no failing test demanded (YAGNI). Every acceptance criterion in `01-spec.md` maps to at least one test.

## Stack

- **JUnit 5** (Jupiter) — `@Test`, `@Nested`, `@ParameterizedTest`, `@DisplayName`.
- **AssertJ** — fluent, readable assertions: `assertThat(x).isEqualTo(y)`, `assertThatThrownBy(...)`. Prefer over JUnit's `assertEquals` for clarity and rich failure messages.
- **Mockito** — mock collaborators in unit tests: `mock`, `when(...).thenReturn(...)`, `verify(...)`.

## Choose the narrowest test that proves the behavior

Test pyramid: many fast unit tests, fewer slice tests, fewest full-context integration tests.

### Plain unit test (no Spring context) — fastest

For service logic. Mock the repository and encoder; no container.

```java
class UserServiceTest {
    private final UserRepository repo = mock(UserRepository.class);
    private final PasswordEncoder encoder = mock(PasswordEncoder.class);
    private final UserService service = new UserService(repo, encoder);

    @Test
    void rejectsDuplicateEmail() {
        when(repo.existsByEmail("a@b.com")).thenReturn(true);
        assertThatThrownBy(() -> service.register(new RegisterUserRequest("a@b.com", "password1234")))
            .isInstanceOf(EmailAlreadyUsedException.class);
    }
}
```

### `@WebMvcTest` — controller slice

Loads only the web layer; mock the service with `@MockitoBean`. Drives the controller through `MockMvc`.

```java
@WebMvcTest(UserController.class)
class UserControllerTest {
    @Autowired MockMvc mvc;
    @MockitoBean UserService service;

    @Test
    void returns201OnRegister() throws Exception {
        mvc.perform(post("/api/users").contentType(APPLICATION_JSON)
                .content("""{"email":"a@b.com","password":"password1234"}"""))
           .andExpect(status().isCreated());
    }
}
```

### `@DataJpaTest` — repository slice

Loads only JPA/repository beans. Test queries, projections, and fetch strategy. Point it at a real Postgres via Testcontainers rather than H2 so dialect-specific behavior matches production.

## `@SpringBootTest` + Testcontainers (Postgres) — integration

For end-to-end wiring against a real database. `@ServiceConnection` (Spring Boot 3.1+) wires the container to the datasource automatically.

```java
@SpringBootTest(webEnvironment = RANDOM_PORT)
@Testcontainers
class UserRegistrationIT {
    @Container @ServiceConnection
    static PostgreSQLContainer<?> postgres = new PostgreSQLContainer<>("postgres:16");

    @Autowired TestRestTemplate rest;

    @Test
    void registersAndPersistsHashedPassword() {
        var resp = rest.postForEntity("/api/users",
            new RegisterUserRequest("a@b.com", "password1234"), UserResponse.class);
        assertThat(resp.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(resp.getBody().email()).isEqualTo("a@b.com");
    }
}
```

Use Testcontainers over an in-memory DB whenever SQL/dialect fidelity matters (migrations, native queries, locking).

## Test naming and structure

- Name the behavior, not the method: `rejectsDuplicateEmail`, `returns201OnRegister`. Use `@DisplayName` for a full sentence when helpful.
- **Assert one behavior per test.** Multiple assertions are fine when they describe one outcome; unrelated assertions belong in separate tests.
- Arrange-Act-Assert; keep setup in `@BeforeEach` or builders, not copy-paste.
- Integration test classes end in `IT` (Failsafe) so `./mvnw verify` runs them separately from fast unit tests (`./mvnw test`).

## Checklist

- [ ] Every acceptance criterion has a test; tests were written before the code (TDD).
- [ ] The narrowest sufficient test type is used (unit > slice > full context).
- [ ] Controllers via `@WebMvcTest`, repositories via `@DataJpaTest`, wiring via `@SpringBootTest`.
- [ ] Integration tests use Testcontainers Postgres, not H2, where dialect matters.
- [ ] Names describe behavior; each test asserts one behavior.

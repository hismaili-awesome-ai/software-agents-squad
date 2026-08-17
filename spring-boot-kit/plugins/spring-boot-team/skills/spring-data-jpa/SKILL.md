---
name: spring-data-jpa
description: Use when designing entities, repositories, transactions, fetch strategy, migrations, or concurrency for a Spring Data JPA persistence layer. Covers N+1 avoidance, DTO projections, transaction boundaries, Flyway/Liquibase, and optimistic locking.
---

# Spring Data JPA

Persistence idioms for the team. Ground claims in the Spring Data JPA reference and the Jakarta Persistence spec (`docs.spring.io`, `jakarta.ee`); see `spring-boot-team:authoritative-references`.

## Entity design

- One aggregate root per transaction boundary. Keep entities focused; do not model the whole schema as one graph of eager relationships.
- Prefer `FetchType.LAZY` on every `@ManyToOne` and `@OneToMany`. The JPA default for `@ManyToOne`/`@OneToOne` is EAGER — override it explicitly.
- Give every entity a surrogate key (`@Id @GeneratedValue`). Implement `equals`/`hashCode` on a stable business key or the assigned id, never on a mutable field or the whole object.
- Do not expose entities across the web boundary — map to DTOs (see `spring-boot-conventions`).

```java
@Entity
class Order {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    private Customer customer;

    @Version
    private long version;
}
```

## Repositories

- Extend `JpaRepository<T, ID>` (or `Repository`) and prefer derived query methods for simple lookups.
- Use `@Query` (JPQL) for anything non-trivial; keep queries in the repository, not scattered in services.
- **Never build queries by string concatenation.** Use named/positional parameters (`:email`) — this is the primary defense against SQL/JPQL injection.

```java
interface OrderRepository extends JpaRepository<Order, Long> {
    @Query("select o from Order o where o.customer.email = :email")
    List<Order> findByCustomerEmail(@Param("email") String email);
}
```

## Transaction boundaries

- Transactions belong on the **service** layer, not the controller or repository.
- Annotate read paths `@Transactional(readOnly = true)` and write paths `@Transactional`. Read-only lets the provider skip dirty-checking and hints the driver.
- A single service method is one atomic unit of work (ACID). Do not span external calls that can't be rolled back inside a DB transaction.
- Self-invocation does not go through the proxy — calling one `@Transactional` method from another method in the same bean bypasses the advice.

## Fetch strategy and N+1 avoidance

The N+1 problem: loading N parents then firing one query per parent for a lazy association. Detect it by watching SQL logs (`spring.jpa.show-sql` in dev) for repeated identical selects.

Fixes, in order of preference:

1. **Fetch join** for a specific query:
   ```java
   @Query("select o from Order o join fetch o.customer where o.status = :s")
   List<Order> findWithCustomer(@Param("s") Status s);
   ```
2. **`@EntityGraph`** to declare what to load without rewriting the query:
   ```java
   @EntityGraph(attributePaths = "customer")
   List<Order> findByStatus(Status status);
   ```
3. **DTO projection** when you only need a few columns — avoids loading the entity graph at all.

Do not "fix" N+1 by switching associations to EAGER — that just moves the cost and breaks other queries.

## DTO projections

Read-only queries should select exactly what they need:

- **Interface projection** — declare getters; Spring builds the projection.
  ```java
  interface OrderSummary { Long getId(); String getCustomerEmail(); }
  List<OrderSummary> findByStatus(Status status);
  ```
- **Constructor (DTO) expression** in JPQL for record targets:
  ```java
  @Query("select new com.example.order.OrderSummary(o.id, o.customer.email) from Order o")
  List<OrderSummary> summaries();
  ```

Projections cut fetch size and sidestep lazy-loading and N+1 on read paths.

## Migrations (Flyway or Liquibase)

- The schema is owned by versioned migrations, not `spring.jpa.hibernate.ddl-auto`. Set `ddl-auto: validate` (or `none`) outside of throwaway prototypes.
- **Flyway**: SQL files `db/migration/V1__init.sql`, `V2__add_orders.sql`. Never edit an applied migration — add a new one.
- **Liquibase**: changelogs under `db/changelog/`. Same immutability rule.
- Migrations are forward-only and reviewed like code; they are part of the deliverable.

## Optimistic locking (`@Version`, ACID)

- Add a `@Version` field (`long`/`int` or `@Version Instant`) to entities with concurrent writers. JPA increments it on update and throws `OptimisticLockException`/`ObjectOptimisticLockingFailureException` if the version changed under you — preventing lost updates.
- Optimistic locking suits low-contention data (no DB locks held). Reach for pessimistic locking (`@Lock(LockModeType.PESSIMISTIC_WRITE)`) only under genuine high contention, and document the choice in an ADR.

## Checklist

- [ ] Associations are LAZY unless a measured reason says otherwise.
- [ ] Queries use parameters; no string concatenation.
- [ ] `@Transactional(readOnly=true)` on reads, `@Transactional` on writes, at the service layer.
- [ ] Read paths that would N+1 use fetch join, `@EntityGraph`, or a projection.
- [ ] Schema changes ship as new, immutable migrations; `ddl-auto` is `validate`/`none`.
- [ ] Concurrently-updated entities carry `@Version`.

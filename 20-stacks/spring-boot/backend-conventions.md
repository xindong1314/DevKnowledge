---
title: Java 后端开发规范（JDK 17 + Spring Boot 3 + MyBatis-Plus + Spring Security 6）
tags: [spring-boot, java17, mybatis-plus, spring-security, conventions, api-design, ai-assisted-development]
applies_to: JDK 17, Spring Boot 3.x（Spring Framework 6, Jakarta EE 9+）, Spring Security 6, MyBatis-Plus（Boot 3 starter）, PageHelper, Lombok, Maven
status: draft
verified_at:
sources:
  - https://docs.spring.io/spring-boot/
  - https://docs.spring.io/spring-security/reference/
  - https://docs.spring.io/spring-security/reference/servlet/oauth2/resource-server/jwt.html
  - https://baomidou.com/
  - https://mybatis.org/spring-boot-starter/
---

# 问题

让人和 AI 编码代理在写后端代码时遵循同一套约定：分层、接口契约、返回体、异常、校验、权限、MyBatis-Plus、测试。
项目内 `CLAUDE.md` 应引用本文，项目自身的代码和文档与本文冲突时以项目为准。

标记说明：**【待定】** 表示尚未决策，不要当成既定事实。

# 核心结论

## 1. 技术基线

| 项 | 约定 |
|---|---|
| JDK | 17，可用 record、switch 表达式、文本块、`var`（局部） |
| Spring Boot | 3.x。注意包名已从 `javax.*` 迁到 `jakarta.*` |
| 持久层 | MyBatis-Plus，Boot 3 必须用 `mybatis-plus-spring-boot3-starter`；**不要再同时引入 `mybatis-spring-boot-starter`** |
| 分页 | PageHelper（选 Boot 3 兼容版本），与 MP 分页的分工见第 8 节 |
| 逻辑删除 | 使用，基于 MP 的 `@TableLogic`，见第 8 节 |
| 接口文档 | springdoc-openapi 2.x（`springdoc-openapi-starter-webmvc-ui`） |
| 构建 | Maven |
| 权限框架 | Spring Security 6 + JWT（无状态），见第 7 节 |
| 简化代码 | Lombok：Entity、Service 等普通类可用；请求/响应 DTO 优先用 record |

## 2. 分层与包结构

```text
com.example.app
├── common/            通用：Result、错误码、异常、工具、常量
├── config/            配置类：Security、OpenAPI、MyBatis 等
└── module/
    └── order/                     按业务模块分包，不按技术层分包
        ├── controller/            OrderController
        ├── service/               OrderService + impl
        ├── mapper/                OrderMapper（接口）
        ├── entity/                与表一一对应的实体
        └── dto/                   请求/响应对象（CreateOrderRequest、OrderVO）
```

依赖方向只允许：`controller → service → mapper`。

- Controller：只做参数接收、校验触发、调用 Service、包装返回。**不写业务逻辑，不直接调用 Mapper。**
- Service：业务规则、事务边界、权限的数据范围判断。
- Mapper：只做数据访问，不含业务判断。
- Entity 不直接作为接口入参或出参，对外一律使用 DTO/VO，避免泄漏字段（如密码、内部状态）。
- 跨模块调用走对方的 Service 接口，不直接访问对方的 Mapper 和表。

## 3. 依赖注入与代码风格

- 使用**构造器注入**，字段用 `private final`，不使用 `@Autowired` 字段注入。
- 只有一个构造器时可省略 `@Autowired`；配合 Lombok 用 `@RequiredArgsConstructor` 生成构造器。
- Lombok 使用边界：
  - 允许：`@Getter`、`@Setter`、`@Slf4j`、`@RequiredArgsConstructor`、Entity 上的 `@Data`。
  - 避免：`@Builder` 与 MP 实体混用时要同时保留无参构造；`@EqualsAndHashCode` 不要包含关联对象，防止循环引用。
  - 请求/响应 DTO 用 record，不需要 Lombok。
- 类与方法保持单一职责；一个方法过长就拆分。
- 日志使用 SLF4J，不用 `System.out`。**日志中不得输出密码、令牌、身份证号等敏感信息。**
- 魔法值提取为常量或枚举。

## 4. 接口契约（接口先行）

接口先于实现定义，存放在 `docs/api/<模块>.md` 或 OpenAPI 文件中。每个接口必须写明：

| 项 | 说明 |
|---|---|
| 路径与方法 | 例：`POST /api/v1/orders` |
| 功能说明 | 一句话 |
| 权限 | 是否需登录、所需角色/权限码、数据范围（仅本人 / 本部门 / 全部） |
| 请求参数 | 字段、类型、必填、校验规则 |
| 响应结构 | 成功与失败示例 |
| 业务规则 | 关键判断与对应错误码 |
| 涉及的表 | 读写哪些表 |

REST 约定：

- 路径用名词复数和小写短横线，如 `/api/v1/order-items`；版本放在路径前缀。
- 方法语义：`GET` 查询、`POST` 创建、`PUT` 整体更新、`PATCH` 局部更新、`DELETE` 删除。
- 成功创建返回 201；无内容返回 204；其余按统一返回体。
- 分页参数统一为 `pageNum`、`pageSize`，设置 `pageSize` 上限。
- 实现必须与契约一致；实现中发现契约有问题，先改文档再改代码。

## 5. 统一返回体与错误码

**已决策：采用"HTTP 状态码 + 业务码"。** HTTP 状态码表达错误大类（400 参数错误、401 未登录、403 无权限、404 不存在、409 冲突、500 服务端错误），
响应体的 `code` 表达具体业务原因。这样网关、监控和客户端不解析响应体也能识别错误。

```java
public record Result<T>(int code, String message, T data) {
    public static <T> Result<T> ok(T data) { return new Result<>(0, "OK", data); }
    public static Result<Void> ok() { return ok(null); }
    public static Result<Void> fail(int code, String message) { return new Result<>(code, message, null); }
}
```

- `code = 0` 表示成功；业务错误码按模块划分号段（例：`10xxx` 用户、`20xxx` 订单），集中定义在枚举中。
- 业务异常统一抛 `BusinessException(ErrorCode)`，由全局异常处理器转换，**Service 内不要自行拼装返回体**。
- 也可使用 Spring 6 内置的 `ProblemDetail`（RFC 9457）作为错误体格式，二选一，不要混用。

## 6. 全局异常处理与参数校验

```java
@RestControllerAdvice
public class GlobalExceptionHandler {

    @ExceptionHandler(BusinessException.class)
    public ResponseEntity<Result<Void>> handleBusiness(BusinessException e) {
        return ResponseEntity.status(e.getHttpStatus())
                .body(Result.fail(e.getCode(), e.getMessage()));
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<Result<Void>> handleValid(MethodArgumentNotValidException e) {
        String msg = e.getBindingResult().getFieldErrors().stream()
                .map(f -> f.getField() + ": " + f.getDefaultMessage())
                .collect(java.util.stream.Collectors.joining("; "));
        return ResponseEntity.badRequest().body(Result.fail(40000, msg));
    }

    @ExceptionHandler(Exception.class)
    public ResponseEntity<Result<Void>> handleUnknown(Exception e) {
        // 记录完整堆栈，但不要把堆栈或内部信息返回给客户端
        log.error("Unhandled exception", e);
        return ResponseEntity.status(500).body(Result.fail(50000, "服务器内部错误"));
    }
}
```

- 校验使用 `jakarta.validation`：Controller 参数加 `@Valid`（或 `@Validated`）。
- 请求 DTO 用 record + 校验注解：

```java
public record CreateOrderRequest(
        @NotNull Long productId,
        @Min(1) @Max(99) int quantity,
        @Size(max = 200) String remark) {}
```

- 校验分两层：格式校验在 DTO（注解）；业务校验（库存、状态）在 Service。

## 7. 权限

**已决策：使用 Spring Security 6，认证方式为 JWT（无状态）。** JWT 细节见本节末尾的"JWT 认证"。

- 采用 `SecurityFilterChain` Bean 配置；**不再使用已移除的 `WebSecurityConfigurerAdapter`**。
- 请求匹配使用 `authorizeHttpRequests` + `requestMatchers`（Security 6 写法，旧的 `authorizeRequests`、`antMatchers` 已不再使用）。
- 未登录返回 401、无权限返回 403，通过自定义 `AuthenticationEntryPoint` 和 `AccessDeniedHandler` 输出统一返回体，与第 5 节保持一致。
- 开启 `@EnableMethodSecurity`，在 Controller 或 Service 方法上使用 `@PreAuthorize`：

```java
@PreAuthorize("hasAuthority('order:create')")
@PostMapping
public Result<OrderVO> create(@Valid @RequestBody CreateOrderRequest req) { ... }
```

- 权限分两类，缺一不可：
  1. **功能权限**：能不能调这个接口（角色/权限码），用注解声明。
  2. **数据权限**：能看或改哪些数据（本人/部门），必须在 Service 或 SQL 条件中强制落实。**越权访问（IDOR）是最常见漏洞，不能只靠前端隐藏。**
- 接口文档里为每个接口写明两类权限；每个受保护接口至少有一个"无权限/越权访问被拒绝"的测试。
- 密码使用 `BCryptPasswordEncoder`（或 `DelegatingPasswordEncoder`）存储；密钥、令牌密钥放环境变量或配置中心，不进仓库。

### JWT 认证

**方案选择：** 使用 Spring Security 内置的 OAuth2 Resource Server（`spring-boot-starter-oauth2-resource-server`）校验 JWT，
令牌由本服务自己签发（`NimbusJwtEncoder`）。好处是校验、过期、签名算法检查由框架维护，不必自写过滤器。
备选方案是自写 `OncePerRequestFilter` + jjwt，灵活但安全细节要自己负责；二选一，不要混用。

**令牌设计：**

| 项 | 约定 |
|---|---|
| 令牌类型 | Access Token（短期）+ Refresh Token（长期） |
| 有效期 | Access 15～30 分钟；Refresh 7 天左右，具体【按业务调整】 |
| 传输 | `Authorization: Bearer <token>` 请求头 |
| 签名算法 | HS256 起步（单服务）；多服务或需要对外验签时改用 RS256/ES256 |
| 密钥 | 至少 256 位随机密钥，来自环境变量，**不得写进代码或仓库** |
| 标准字段 | `sub`=用户 ID、`jti`=令牌唯一 ID、`iat`、`exp` |
| 自定义字段 | `authorities`（权限码列表）。**不要放密码、手机号、身份证等敏感信息**，JWT 载荷只是 Base64 编码，不是加密 |

**接口约定：**

- `POST /api/v1/auth/login`：校验账号密码，返回 access + refresh（放行，无需登录）。
- `POST /api/v1/auth/refresh`：用 refresh 换新的 access（放行）。刷新时建议同时轮换 refresh token，旧的立即作废。
- `POST /api/v1/auth/logout`：作废当前令牌。
- 登录失败的提示统一为"账号或密码错误"，不区分账号不存在或密码错误；登录接口要做限流或失败次数锁定。

**无状态下的注销与踢人：**

JWT 签发后在过期前默认一直有效，所以必须额外处理：

- 注销、改密码、被禁用时，把该令牌的 `jti` 写入 Redis 黑名单，TTL 设为令牌剩余有效期；校验时增加一个 `OAuth2TokenValidator` 检查黑名单。
- 或在用户表维护 `token_version`，令牌里带版本号，不一致即失效。
- 权限变更不会立即反映到已签发的令牌里，这是 JWT 的固有取舍：靠短有效期兜底，或每次从 Redis 缓存重新加载权限。需要即时生效的场景用黑名单或版本号。

**配置骨架**（示意，需在最小项目中验证）：

```java
@Configuration
@EnableMethodSecurity
public class SecurityConfig {

    @Bean
    SecurityFilterChain filterChain(HttpSecurity http,
                                    JwtAuthenticationConverter converter,
                                    AuthenticationEntryPoint entryPoint,
                                    AccessDeniedHandler deniedHandler) throws Exception {
        http
            .csrf(AbstractHttpConfigurer::disable)   // Bearer 头认证、无 Cookie 会话，可关闭 CSRF
            .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(a -> a
                .requestMatchers("/api/v1/auth/login", "/api/v1/auth/refresh").permitAll()
                .requestMatchers("/v3/api-docs/**", "/swagger-ui/**").permitAll() // 生产环境应关闭或加保护
                .anyRequest().authenticated())
            .oauth2ResourceServer(o -> o
                .jwt(j -> j.jwtAuthenticationConverter(converter))
                .authenticationEntryPoint(entryPoint))
            .exceptionHandling(e -> e.accessDeniedHandler(deniedHandler));
        return http.build();
    }

    @Bean
    JwtAuthenticationConverter jwtAuthenticationConverter() {
        var authorities = new JwtGrantedAuthoritiesConverter();
        authorities.setAuthoritiesClaimName("authorities");
        authorities.setAuthorityPrefix("");          // 权限码本身已是 order:create，不加 SCOPE_ 前缀
        var converter = new JwtAuthenticationConverter();
        converter.setJwtGrantedAuthoritiesConverter(authorities);
        return converter;
    }

    @Bean
    JwtDecoder jwtDecoder(SecretKey key) {
        return NimbusJwtDecoder.withSecretKey(key).macAlgorithm(MacAlgorithm.HS256).build();
    }

    @Bean
    JwtEncoder jwtEncoder(SecretKey key) {
        return new NimbusJwtEncoder(new ImmutableSecret<>(key));
    }
}
```

**注意：**

- 前端不要把令牌放进 URL；存储位置（内存、`localStorage`、HttpOnly Cookie）各有 XSS/CSRF 取舍，由前端按风险决定。若改用 Cookie 传输，则不能再关闭 CSRF。
- 令牌校验失败（过期、签名错误、被拉黑）统一返回 401，业务码区分"已过期"与"无效"，便于前端决定刷新还是重新登录。
- 跨域（CORS）在 Security 层配置，并且放行 `Authorization` 头，不要直接开放所有来源。

## 8. MyBatis-Plus、PageHelper 与逻辑删除

### 基本约定

- Mapper 继承 `BaseMapper<T>`，统一用 `@MapperScan` 扫描；简单 CRUD 用 MP 提供的方法，复杂查询（多表关联、统计）写 XML。
- Service 可继承 `IService` / `ServiceImpl`，但业务方法写在自己的 Service 里，不要把 `IService` 的通用方法直接暴露给 Controller。
- **只使用 `#{}` 传参；`${}` 仅用于经过白名单校验的表名或排序字段。** 否则有 SQL 注入风险。
- MP 条件构造器优先用 `LambdaQueryWrapper`，避免写死字符串列名。
- 禁止 `select *`，XML 中明确列出字段；列表查询必须分页或限制条数。
- 批量操作用批量 SQL 或 `saveBatch`，不要在循环中逐条执行。
- 表约定：主键 `id`，必备 `create_time`、`update_time`、`deleted`。创建/更新时间用 MP 的 `MetaObjectHandler` 自动填充。

### 逻辑删除

```yaml
mybatis-plus:
  global-config:
    db-config:
      logic-delete-field: deleted   # 全局逻辑删除字段
      logic-delete-value: 1
      logic-not-delete-value: 0
```

```java
@Data
@TableName("orders")
public class Order {
    @TableId(type = IdType.AUTO)
    private Long id;
    // ...
    @TableLogic
    private Integer deleted;
}
```

- MP 自带的方法（`deleteById`、`selectList` 等）会自动把删除改为 `update` 并在查询时追加 `deleted = 0`。
- **自己写的 XML / 注解 SQL 不会自动加逻辑删除条件，必须手动写 `deleted = 0`。** 这是最常见的数据泄漏点，代码评审时重点检查。
- 唯一索引要考虑已删除记录：同一业务键被删除后再创建会冲突，需要把 `deleted` 或删除时间纳入唯一索引，或删除时改写业务键。
- 逻辑删除的数据需要定期清理或归档，否则表会持续膨胀。

### 分页（MP 与 PageHelper 的分工）

两者都能分页，**同一个查询只能用其中一种，不要叠加**，否则可能出现重复分页或 count 异常。建议分工：

| 场景 | 使用 |
|---|---|
| 调用 MP 的 `selectPage` / `Page<T>` | MP 自带 `PaginationInnerInterceptor`（需在配置类中注册为 Bean） |
| 自己写的 XML 复杂查询 | PageHelper：`PageHelper.startPage(...)` 紧跟在查询之前调用 |

- `PageHelper.startPage` 与真正的查询之间不要插入其他查询，否则分页会作用到错误的 SQL。
- 对外统一用自己定义的分页结果对象（如 `PageResult<T>`），不要把 `Page`、`PageInfo` 直接返回给前端。
- `pageSize` 必须设置上限（例如 100）。
- PageHelper 的 Boot 3 starter 版本以及它与 `mybatis-plus-spring-boot3-starter` 同时存在时的自动配置是否冲突，**需要在最小项目里验证**（见"验证方法"）。如果出现冲突，退一步统一只用 MP 分页。

## 9. 事务

- 事务边界放在 **Service 层**，对需要原子性的方法加 `@Transactional(rollbackFor = Exception.class)`。
- `@Transactional` 基于代理：**同类内部方法互相调用不生效**；`private` 方法上无效。
- 事务内不要做远程调用、发消息、长耗时操作。
- 只读查询可用 `@Transactional(readOnly = true)`。

## 10. 配置

- 使用 `application.yml`，按环境拆分 `application-dev.yml`、`application-prod.yml`。
- 配置绑定优先用 `@ConfigurationProperties`（可配 record），少用零散的 `@Value`。
- 数据库密码、JWT 密钥、第三方密钥通过环境变量注入，不得提交到 Git。

## 11. 测试

| 层 | 工具 | 说明 |
|---|---|---|
| Service 单元测试 | JUnit 5 + Mockito | 覆盖业务规则和边界 |
| Controller 测试 | `@WebMvcTest` + MockMvc | 覆盖参数校验、权限、返回格式 |
| 集成测试 | `@SpringBootTest` + Testcontainers（MySQL/Redis） | 覆盖 Mapper 与关键流程 |

- 每个接口至少覆盖：成功、参数错误、未登录、无权限/越权、业务规则失败。
- Bug 修复先写能复现问题的测试。

## 12. 面向 AI 编码代理的规则

写进项目 `CLAUDE.md` 时可直接引用以下要求：

1. 先读 `docs/api/` 中对应接口契约，实现必须与之一致；发现契约问题先提出，不要擅自改变行为。
2. 一次只实现一个接口，附带测试，运行测试通过后再继续。
3. 不得修改与当前任务无关的文件，不得引入未经确认的新依赖。
4. 不得为通过测试而修改或删除测试、写死返回值。
5. 涉及权限、事务、SQL 拼接的改动，在提交说明中单独列出，便于人工重点审查。
6. 使用库的 API 前，确认其与 Spring Boot 3 / JDK 17 兼容；不确定时查官方文档，不要凭记忆编造。

# 常见错误

- 在 Boot 3 项目中仍使用 `javax.validation`、`javax.servlet`，应改为 `jakarta.*`。
- 依赖了面向 Boot 2 的 starter（MyBatis、MyBatis-Plus、PageHelper 等），启动报错或行为异常。
- 同时引入 `mybatis-spring-boot-starter` 和 `mybatis-plus-spring-boot3-starter`，造成自动配置冲突。
- 自写 SQL 忘记加 `deleted = 0`，查出已删除数据。
- MP 分页与 PageHelper 对同一查询叠加使用。
- 沿用 Security 5 的写法（`antMatchers`、`WebSecurityConfigurerAdapter`），在 Security 6 中编译或运行失败。
- 只做功能权限，不做数据权限，导致越权读取他人数据。
- Controller 直接返回 Entity，泄漏敏感字段。
- `@Transactional` 加在同类内部被调用的方法上，事务不生效。
- 全局异常处理器吞掉异常且不记录日志，线上无法排查。
- 用 `${}` 拼接用户输入，造成 SQL 注入。

# 验证方法

本文为 `draft`，下列项目验证后再升级为 `verified`：

- [ ] 在一个最小的 Boot 3 + JDK 17 + MyBatis-Plus 项目中跑通第 2、5、6 节示例
- [ ] 验证 MP 与 PageHelper 同时引入时能正常启动、两种分页各自正确，并记录兼容版本
- [ ] 验证逻辑删除：MP 方法自动过滤，自写 XML 需手动加条件
- [ ] 核对各依赖的 Boot 3 兼容版本，并补充具体 Maven 版本号
- [ ] 验证第 7 节 JWT 骨架：登录签发、携带令牌访问、过期返回 401、无权限返回 403、黑名单注销生效
- [ ] 确认令牌有效期、签名算法（HS256 或 RS256）、刷新令牌是否轮换
- [ ] 对照官方文档复核第 7、9 节的细节

# 相关笔记

- [Spring Boot 入口](README.md)
- [知识库维护原则](../../10-principles/knowledge-base-maintenance.md)
- 后续建议新增：接口契约模板（`40-patterns/`）、权限方案决策（`60-decisions/`）

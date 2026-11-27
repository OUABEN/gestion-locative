package com.gestionlocative.loyers.client;

import static org.assertj.core.api.Assertions.assertThat;

import com.gestionlocative.loyers.config.LoyersProperties;
import com.gestionlocative.loyers.security.AuthenticatedUser;
import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.atomic.AtomicReference;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.client.RestClient;

class BiensRestClientTest {

    @AfterEach
    void clearSecurityContext() {
        SecurityContextHolder.clearContext();
    }

    @Test
    void patchStatutSupportsPatchAndForwardsTheUserJwt() throws Exception {
        AtomicReference<String> method = new AtomicReference<>();
        AtomicReference<String> authorization = new AtomicReference<>();
        HttpServer server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext("/api/biens", exchange -> {
            method.set(exchange.getRequestMethod());
            authorization.set(exchange.getRequestHeaders().getFirst("Authorization"));
            exchange.getRequestBody().readAllBytes();
            exchange.sendResponseHeaders(204, -1);
            exchange.close();
        });
        server.start();

        try {
            String token = "unit-test-token";
            AuthenticatedUser user = new AuthenticatedUser("user-id", "BAILLEUR", null, token);
            SecurityContextHolder.getContext().setAuthentication(
                    new UsernamePasswordAuthenticationToken(user, token, List.of()));
            String baseUrl = "http://127.0.0.1:" + server.getAddress().getPort();
            LoyersProperties properties = new LoyersProperties(
                    5, 30, new LoyersProperties.Services("http://localhost:8082", baseUrl));

            BiensRestClient client = new BiensRestClient(properties, RestClient.builder());
            assertThat(client.changerStatut(UUID.randomUUID(), "OCCUPE")).isTrue();

            assertThat(method.get()).isEqualTo("PATCH");
            assertThat(authorization.get()).isEqualTo("Bearer " + token);
        } finally {
            server.stop(0);
        }
    }
}

package com.app.backend.config;

import com.azure.storage.blob.BlobServiceClient;
import com.azure.storage.blob.models.PublicAccessType;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
class DemoBlobSetup {
    @Bean
    ApplicationRunner prepareDemoStorage(
            BlobServiceClient client,
            @Value("${spring.cloud.azure.storage.blob.container-name}") String containerName) {
        return args -> {
            var container = client.getBlobContainerClient(containerName);
            container.createIfNotExists();
            // The demo browser opens a Blob URL directly. Only fictitious files belong here.
            container.setAccessPolicy(PublicAccessType.BLOB, null);
        };
    }
}

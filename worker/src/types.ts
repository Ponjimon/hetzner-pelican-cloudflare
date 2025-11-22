export interface Env {
    HETZNER_API_TOKEN: string;
    HETZNER_FIREWALL_ID: string;
    WEBHOOK_SECRET: string;
}

export interface FirewallRule {
    direction: "in" | "out";
    protocol: "tcp" | "udp" | "icmp" | "esp" | "gre";
    port?: string;
    source_ips?: string[];
    destination_ips?: string[];
    description?: string;
}

export interface FirewallResponse {
    firewall: {
        id: number;
        name: string;
        rules: FirewallRule[];
    }
}

export interface WebhookBody {
    event: "created: Allocation" | "updated: Allocation" | "deleted: Allocation";
    port: number;
    ip: string;
}

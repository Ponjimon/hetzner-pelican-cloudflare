import { Elysia, t } from 'elysia';
import type { Env, FirewallResponse, FirewallRule } from './types';

const app = new Elysia()
  .derive(({ request }) => {
    const env = (request as unknown as { env: Env }).env;
    return { env };
  })
  .post('/', async ({ body, headers, set, env }) => {
    // Auth Check
    if (headers['x-authorization'] !== env.WEBHOOK_SECRET) {
      set.status = 401;
      return "Unauthorized";
    }

    const { event, port } = body;
    const firewallId = env.HETZNER_FIREWALL_ID;

    // Fetch current rules
    const firewallResp = await fetch(`https://api.hetzner.cloud/v1/firewalls/${firewallId}`, {
      headers: { "Authorization": `Bearer ${env.HETZNER_API_TOKEN}` }
    });

    if (!firewallResp.ok) {
      set.status = 500;
      return `Failed to fetch firewall: ${firewallResp.status}`;
    }

    const firewallData = await firewallResp.json() as FirewallResponse;
    let rules: FirewallRule[] = firewallData.firewall.rules;

    // Modify rules
    const description = `Pelican Allocation ${port}`;
    const portStr = String(port);
    
    if (event === "created: Allocation") {
        // Check if exists to avoid duplicates
        const existsTcp = rules.some(r => r.port === portStr && r.protocol === "tcp" && r.direction === "in");
        const existsUdp = rules.some(r => r.port === portStr && r.protocol === "udp" && r.direction === "in");
        
        let modified = false;

        if (!existsTcp) {
            rules.push({
                direction: "in",
                protocol: "tcp",
                port: portStr,
                source_ips: ["0.0.0.0/0", "::/0"],
                description: description
            });
            modified = true;
        }
        
        if (!existsUdp) {
             rules.push({
                direction: "in",
                protocol: "udp",
                port: portStr,
                source_ips: ["0.0.0.0/0", "::/0"],
                description: description
            });
            modified = true;
        }

        if (!modified) {
             return "Rules already exist";
        }

    } else if (event === "deleted: Allocation") {
        const initialLength = rules.length;
        rules = rules.filter(r => r.port !== portStr);
        if (rules.length === initialLength) {
             return "Rule not found, nothing to delete";
        }
    } else {
        // updated: Allocation
        return "Event ignored";
    }

    // Apply rules
    const updateResp = await fetch(`https://api.hetzner.cloud/v1/firewalls/${firewallId}/actions/set_rules`, {
        method: "POST",
        headers: {
            "Authorization": `Bearer ${env.HETZNER_API_TOKEN}`,
            "Content-Type": "application/json"
        },
        body: JSON.stringify({ rules })
    });

    if (!updateResp.ok) {
        const err = await updateResp.text();
        set.status = 500;
        return `Failed to update firewall: ${err}`;
    }

    return "Firewall updated successfully";
  }, {
    body: t.Object({
      event: t.Union([
        t.Literal("created: Allocation"),
        t.Literal("updated: Allocation"),
        t.Literal("deleted: Allocation")
      ]),
      port: t.Number(),
      ip: t.String()
    }),
    headers: t.Object({
      'x-authorization': t.String()
    })
  });

export default {
  fetch(request: Request, env: Env, ctx: ExecutionContext) {
    Object.assign(request, { env });
    return app.fetch(request);
  }
};

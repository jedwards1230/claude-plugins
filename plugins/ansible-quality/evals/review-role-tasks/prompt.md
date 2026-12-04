---
description: "Review a role's tasks before a prod run"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Review this role's tasks/main.yml before I run it against prod:

```yaml
- name: Install packages
  apt: name={{ item }} state=latest
  with_items: [nginx, certbot]
- name: Write db creds
  template: src=creds.j2 dest=/etc/app/creds.env mode=0644
  vars:
    db_password: "{{ vault_db_password }}"
- name: restart nginx
  command: systemctl restart nginx
```

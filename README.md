<br /><br />

<p align="center">
  <b>Straventa</b>
</p>
<p align="center"><b>Modern project management for all teams</b></p>

---

**Straventa** is a self-hosted project management platform to track issues, run cycles, and manage product roadmaps — without the chaos of managing the tool itself.

> Straventa is a fork of the open-source [Plane](https://github.com/makeplane/plane) project, licensed under the GNU Affero General Public License v3.0. We are grateful to the Plane team and contributors for their work. This fork is maintained by Straventa for our own deployments; it is not affiliated with or endorsed by Plane Software, Inc., and "Plane" is a trademark of its respective owner.

## 🚀 Installation

Straventa self-hosts the same way upstream Plane does — via Docker Compose or Kubernetes. See [CONTRIBUTING.md](./CONTRIBUTING.md) for local development, and the `docker-compose.yml` / `deployments/` directory in this repository for deployment manifests.

`Instance admins` can configure instance settings via the God-mode admin app (`apps/admin`).

## 🌟 Features

- **Work Items** — create and manage tasks with a rich text editor that supports file uploads, sub-properties, and cross-references.
- **Cycles** — track team progress with burn-down charts and other insights.
- **Modules** — break complex projects into smaller, manageable units.
- **Views** — build filters to surface only the most relevant work items; save and share them.
- **Pages** — capture and organize ideas with a rich text editor.
- **Analytics** — real-time insight across your data to spot trends and remove blockers.

## 🛠️ Local development

See [CONTRIBUTING.md](./CONTRIBUTING.md). Quick reference (also in [AGENTS.md](./AGENTS.md)):

```bash
pnpm install
pnpm dev      # web:3000, admin:3001
pnpm check    # format + lint + types
```

## ⚙️ Built with

[![React Router](https://img.shields.io/badge/-React%20Router-CA4245?logo=react-router&style=for-the-badge&logoColor=white)](https://reactrouter.com/)
[![Django](https://img.shields.io/badge/Django-092E20?style=for-the-badge&logo=django&logoColor=green)](https://www.djangoproject.com/)
[![Node JS](https://img.shields.io/badge/node.js-339933?style=for-the-badge&logo=Node.js&logoColor=white)](https://nodejs.org/en)

## 🛡️ Security

If you discover a security vulnerability, please report it responsibly instead of opening a public issue. See the [Security policy](./SECURITY.md). To disclose a security issue, email **support@straventa.com**.

## 🔄 Staying in sync with upstream

This is a long-lived fork. Pull security and feature fixes from upstream Plane on a regular cadence — see the "Upstream sync" section in [AGENTS.md](./AGENTS.md) for the runbook.

## 📜 License & source offer

This project is licensed under the [GNU Affero General Public License v3.0](./LICENSE.txt) (AGPL-3.0-only), the same license as upstream Plane.

Because Straventa is served as a network application, the AGPL §13 network-use clause applies: the complete corresponding source for any deployed instance is offered to its users. The canonical source is published at **https://github.com/straventa/plane-fork** and linked from the application's auth-screen footer.

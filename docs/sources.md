# Sources

Starting list for the state of the art. Read each source in full before citing it: so far only the abstracts, excerpts or bibliographic details have been checked.

## Reference documents

- S. Rose, O. Borchert, S. Mitchell, S. Connelly, *Zero Trust Architecture*, NIST SP 800-207, August 2020. https://doi.org/10.6028/NIST.SP.800-207
- ANSSI, *Le modèle Zero Trust*, avis scientifique et technique, April 2021. https://cyber.gouv.fr/sites/default/files/2021/04/anssi-avis_scientifiques_et_techniques-modele_zero_trust.pdf
- ANSSI, *Modèle Zero Trust : les fondamentaux*, v1.0, June 2025. https://cyber.gouv.fr/sites/default/files/document/anssi-fondamentaux-zero-trust-v1.0.pdf

## Zero Trust surveys

- M. L. Gambo, A. Almulhem, *Zero Trust Architecture: A Systematic Literature Review*, 2025. https://arxiv.org/abs/2503.11659
- A. I. Weinberg, K. Cohen, *Zero Trust Implementation in the Emerging Technologies Era: Survey*, 2024. https://arxiv.org/abs/2401.09575

## Encrypted tunnels

- H. Djuitcheu et al., *Lightweight Security for Private Networks: Real-World Evaluation of WireGuard*, 2025. https://arxiv.org/abs/2512.10135
- P. G. Kannan et al., *Benchmarking tunnel and encryption methodologies in cloud environments*, 2022. https://arxiv.org/abs/2203.02142

These studies do not all rank WireGuard and IPsec the same way: results depend on the environment. In the report, justify WireGuard by cost and simplicity, not by claiming it is always faster.

## Possible gap to position the project

A first quick search found surveys, but no study measuring the same attacks before and after Zero Trust on a hybrid network. Search IEEE Xplore, ACM and MDPI before claiming this gap in the report.

## Testing rules

- AWS, *Penetration Testing* policy. https://aws.amazon.com/security/penetration-testing/
  - Testing your own EC2 instances is allowed without prior approval.
  - Denial of service, port flooding and **login request flooding** are prohibited.
  - Any command-and-control (C2) tool requires prior approval.

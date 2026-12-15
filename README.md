# Trabalho Final ECAC08 – Controle de Nível e Temperatura da Planta LCPIC

**Disciplina:** ECAC08 – Práticas de Controle Industrial (UNIFEI)
**Equipe:** João Vitor Cruz; Kevin Monfredini; Zaqueu Finamore

Sistema de controle e supervisão do nível e da temperatura da água na planta didática do LCPIC.
Um CLP B&R X20CP0483 controla o nível (bomba com inversor) e a temperatura (resistência com chave
estática) com dois controladores PI e garante as condições de segurança do processo. Um
supervisório no Elipse E3, conectado ao CLP por OPC UA, permite ligar e desligar as malhas,
alterar os set points, acompanhar as variáveis em gráficos e visualizar os alarmes.

📄 **Relatório final:** [`docs/relatorio/Relatorio_Final_ECAC08_JZK.pdf`](docs/relatorio/Relatorio_Final_ECAC08_JZK.pdf)

## Tecnologias

- **CLP:** B&R X20CP0483, programado em Texto Estruturado no Automation Studio 4.10
- **Supervisório:** Elipse E3 6.9
- **Comunicação:** OPC UA (`opc.tcp://10.0.0.3:4840`)

## Estrutura do repositório

```
planta_LCPIC.apj      Projeto do Automation Studio
Logical/              Programa do CLP (task Controle, simulador SimPlanta, biblioteca LibPID)
Physical/             Configuração de hardware, I/O e OPC UA
E3/                   Supervisório Elipse E3
docs/calibracao/      Dados de calibração dos sensores
docs/relatorio/       Relatório final (PDF e fonte LaTeX)
```

## Como executar

1. Abrir `planta_LCPIC.apj` no Automation Studio 4.10, com o PC na rede `10.0.0.x`.
2. Conectar ao CLP (`10.0.0.3`) por **ANSL** em *Online → Settings*, compilar e transferir.
3. Abrir `E3/ProjetoControle.dom` no Elipse E3, conferir o endpoint OPC UA e executar o domínio.

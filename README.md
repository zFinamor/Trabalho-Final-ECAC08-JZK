# Trabalho Final ECAC08 – Controle de Nível e Temperatura da Planta LCPIC

**Disciplina:** ECAC08 – Práticas de Controle Industrial (UNIFEI)
**Equipe:** João Vitor Cruz; Kevin Monfredini; Zaqueu Finamore
**Ferramentas:** B&R Automation Studio 4.10 (CLP X20CP0483) · Elipse E3 6.9 (supervisório) · OPC UA

Este repositório contém o programa do CLP e o supervisório desenvolvidos para controlar
o nível e a temperatura da planta didática do LCPIC. Este README também é o **relatório final**
do trabalho: descreve a planta, a modelagem, o projeto e a justificativa dos controladores,
a implementação, a comunicação com o supervisório e o comissionamento na planta real.

---

## Sumário

1. [Estrutura do repositório](#1-estrutura-do-repositório)
2. [Objetivo e requisitos](#2-objetivo-e-requisitos)
3. [Descrição da planta](#3-descrição-da-planta)
4. [Modelagem dos processos](#4-modelagem-dos-processos)
5. [Calibração dos sensores](#5-calibração-dos-sensores)
6. [Projeto dos controladores](#6-projeto-dos-controladores)
7. [Implementação no CLP](#7-implementação-no-clp)
8. [Comunicação CLP ↔ supervisório (OPC UA)](#8-comunicação-clp--supervisório-opc-ua)
9. [Sistema supervisório (Elipse E3)](#9-sistema-supervisório-elipse-e3)
10. [Comissionamento e problemas encontrados](#10-comissionamento-e-problemas-encontrados)
11. [Como executar](#11-como-executar)
12. [Conclusão](#12-conclusão)
13. [Referências](#13-referências)

---

## 1. Estrutura do repositório

```
planta_LCPIC.apj            Projeto do Automation Studio (abrir no AS 4.10)
Logical/
  Global.var                Variáveis de I/O (mapeadas nos cartões)
  Controle/                 Task principal: PI de nível e temperatura + intertravamentos
    Cyclic.st, Init.st      Código em Texto Estruturado (IEC 61131-3)
    Types.typ               Estrutura OPC_typ (interface com o supervisório)
    Variables.var           Variáveis locais e constantes de projeto (calibração, sintonia, limites)
  SimPlanta/                Simulador da planta para testes no ARsim (inativo no CLP real)
  Libraries/LibPID/         Biblioteca própria: bloco FB_PID e funções BitGet/BitSet
Physical/Config1/
  Hardware.hw               Configuração de hardware (CPU, cartões, IP, OPC UA)
  X20CP0483/IoMap.iom       Mapeamento das variáveis nos canais físicos
  X20CP0483/Connectivity/OpcUA/OpcUaMap.uad   Variáveis expostas via OPC UA
E3/
  ProjetoControle.prj       Aplicação do supervisório Elipse E3
  ProjetoControle.dom       Domínio do E3
docs/calibracao/            Dados de calibração dos sensores (valor bruto x grandeza)
```

As pastas `Temp/`, `Binaries/` e `Diagnosis/` são geradas pelo Automation Studio na compilação e
não são versionadas.

---

## 2. Objetivo e requisitos

Elaborar o sistema de controle e supervisão do sistema de nível e temperatura da planta do LCPIC.

**Controle**
- Controle do nível de água por um controlador PID.
- Controle da temperatura da água por um controlador PID.

**Condições de segurança**

| # | Requisito | Onde está no código |
|---|---|---|
| S1 | O controle de temperatura só pode ocorrer com nível de água acima de 12 cm | `permNivelTemp` |
| S2 | Temperatura máxima de 50 °C | `tempAlta` |
| S3 | Nível acima de 25 cm desliga a bomba | `nivelAlto` |
| S4 | Botão de emergência desliga todo o processo e gera alarme no supervisório | `emergencia` |
| S5 | O aquecimento só pode ser acionado com a bomba desligada | `NOT bombaAtiva` |

**Supervisório (Elipse)**
- Uma tela independente para cada malha de controle.
- Ligar/desligar os sistemas de controle, alterar os set points e visualizar o comportamento das
  variáveis controladas.
- Indicação dos alarmes do sistema.

---

## 3. Descrição da planta

A planta é composta por um tanque com resistência de aquecimento, alimentado por uma bomba a partir
de um reservatório inferior. A saída do tanque volta ao reservatório por uma **válvula manual**, de
modo que a água circula em circuito fechado. A abertura dessa válvula define a vazão de saída e,
portanto, a perturbação da malha de nível.

![Configuração de hardware](Physical/Config1/Hardware.jpg)

**Quadro de comando QC-002**

| Componente | Função |
|---|---|
| CLP B&R X20CP0483 + fonte X20PS9600 | Controlador, IP `10.0.0.3` |
| 3 × módulo misto X20CM8281 | Entradas/saídas digitais e analógicas (cartões 1, 2 e 3) |
| Inversor de frequência + bomba | Atuador da malha de nível (comando 0–10 V) |
| Chave estática (conversor a tiristor) Therma TH6200 | Atuador da malha de temperatura (comando em corrente) |
| Contator geral WEG | Alimentação de potência da planta |
| Chave Liga/Desliga, botão de emergência, sinaleiros "Planta ligada" e "Inversor ligado" | Operação local |

**Entradas e saídas utilizadas** (conforme a proposta do trabalho)

| Cartão | Módulo | Canal | Sinal | Variável |
|---|---|---|---|---|
| 1 – Temperatura | `X20CM8281` | DigitalInput01 | Contato do contator geral | `gDI_ContatorGeral` |
| 1 – Temperatura | `X20CM8281` | DigitalInput02 | Botão de emergência | `gDI_Emergencia` |
| 1 – Temperatura | `X20CM8281` | AnalogInput01 | Temperatura da água, 4–20 mA | `gAI_Temperatura` |
| 1 – Temperatura | `X20CM8281` | AnalogOutput01 | Chave estática, 0–20 mA | `gAO_ChaveEstatica` |
| 2 – Nível | `X20CM8281a` | DigitalOutput01 | Habilita inversor | `gDO_HabilitaInversor` |
| 2 – Nível | `X20CM8281a` | AnalogInput01 | Sensor de nível, 4–20 mA | `gAI_Nivel` |
| 2 – Nível | `X20CM8281a` | AnalogOutput01 | Comando do inversor, 0–10 V | `gAO_Inversor` |
| 3 – Fluxo | `X20CM8281b` | AnalogInput01 | Sensor de fluxo, 4–20 mA | `gAI_Fluxo` |

O contato do contator geral e o sensor de fluxo foram mapeados conforme a proposta, mas não
participam da lógica de controle.

---

## 4. Modelagem dos processos

Os modelos foram fornecidos pelo professor (*Modelos dos processos da planta do LCPIC*). Ambos são
de **primeira ordem, sem tempo morto**:

$$G(s) = \frac{K}{\tau s + 1}$$

| Processo | Entrada | Saída | Ganho K | Constante de tempo τ |
|---|---|---|---|---|
| Nível | Tensão no inversor, 0–10 V | Nível, cm | 2,549 cm/V | 151 s (≈ 2,5 min) |
| Temperatura | Corrente na chave estática, 0–20 mA | Temperatura, °C | 19,56 °C/mA | 6173 s (≈ 1 h 43 min) |

Observações:
- O processo de temperatura é muito lento e tem ganho alto: com 20 mA o modelo levaria a água
  cerca de 390 °C acima da temperatura inicial. Na prática o atuador trabalha saturado no início
  de cada degrau, e o limite de 50 °C precisa ser garantido por intertravamento.
- O ganho do nível indica que, com 10 V, o nível em regime chegaria a ~25,5 cm, valor próximo do
  limite de segurança de 25 cm.

---

## 5. Calibração dos sensores

Os sensores entram no CLP como valor bruto inteiro (0 a 32767, canal em 4–20 mA). A conversão para
unidade de engenharia é linear, `valor = A · bruto + B`, com coeficientes obtidos dos dados de
calibração do laboratório (`docs/calibracao/`).

| Sensor | A | B | Constantes no código |
|---|---|---|---|
| Nível | 8,93·10⁻⁴ cm/contagem | 0,183 cm | `NIVEL_A`, `NIVEL_B` |
| Temperatura | 5,03·10⁻³ °C/contagem | −15,2 °C | `TEMP_A`, `TEMP_B` |

- **Nível:** a reta ajusta os 30 pontos (0 a 29 cm) com erro máximo de cerca de 0,6 cm, concentrado
  perto do fundo do tanque. Valores negativos são limitados a 0 cm.
- **Temperatura:** os dados disponíveis vão apenas de 25 a 42 °C. A reta usada foi ajustada aos
  pontos de 32 a 42 °C, onde o erro fica abaixo de 0,5 °C; entre 25 e 30 °C o erro chega a 4,7 °C
  (a leitura fica acima do valor real). Um ajuste de 2º grau foi descartado porque, extrapolado acima de 42 °C,
  a curva "dobra para baixo", o que é perigoso justamente perto do limite de 50 °C.

---

## 6. Projeto dos controladores

### 6.1 Escolha da estrutura: PI

Como os dois processos são de primeira ordem e sem tempo morto, um controlador **PI** é suficiente:
a ação proporcional define a velocidade de resposta e a integral elimina o erro em regime
(inclusive diante da perturbação da válvula manual e das perdas térmicas). A ação derivativa
**não** foi usada (`Td = 0`): ela não traz ganho relevante para processos de primeira ordem e
amplificaria o ruído dos sensores analógicos.

### 6.2 Método de sintonia: SIMC (Skogestad)

Para um processo de primeira ordem sem atraso, as regras SIMC são:

$$K_c = \frac{\tau}{K\,\tau_c} \qquad T_i = \min(\tau,\ 4\,\tau_c)$$

onde τc é a constante de tempo desejada em malha fechada. Foi escolhido **τc = τ/5**: a malha fechada
fica cerca de 5 vezes mais rápida que a malha aberta, sem sobressinal no caso nominal, mantendo uma
margem razoável para os erros do modelo e para a saturação dos atuadores.

A saída dos controladores é em **porcentagem (0–100 %)**, então os ganhos dos modelos foram
convertidos para %:

| Malha | Faixa do atuador para 0–100 % | K em %  | τc | Kc | Ti |
|---|---|---|---|---|---|
| Nível | 3,36 V a 10 V (1 % = 0,0664 V) | 0,169 cm/% | 30,2 s | **29,53 %/cm** | **120,8 s** |
| Temperatura | 0 a 20 mA (1 % = 0,2 mA) | 3,912 °C/% | 1234,6 s | **1,278 %/°C** | **4938 s** |

Na malha de nível, 0 % do controlador corresponde a 11000 contagens (≈ 3,36 V) em vez de 0 V
(constante `AO_BOMBA_MIN`). A ideia era eliminar a zona morta em que a bomba não vence a coluna
d'água. Pelo modelo, porém, essa tensão mínima já sustenta um nível de ~8,6 cm em regime; isso foi
confirmado na planta (ver seção 10).

### 6.3 Desempenho esperado (simulação com o modelo)

Simulação do controlador implementado (PI discreto, Ts = 0,1 s, anti-windup e saturação),
aplicada aos modelos do professor:

| Ensaio | Tempo de acomodação (2 %) | Sobressinal |
|---|---|---|
| Nível de 0 a 15 cm | ≈ 3,4 min | ≈ 0 |
| Temperatura de 25 a 35 °C | ≈ 62 min | ≈ 0,2 °C |

O tempo da malha de temperatura é limitado pela própria dinâmica do processo (τ ≈ 1 h 43 min).

### 6.4 Bloco FB_PID

O controlador foi implementado na biblioteca própria `LibPID` (bloco `FB_PID`), na forma ISA/ideal:

$$u = K_p\left[e + \frac{1}{T_i}\int e\,dt + T_d\,\frac{d(-PV)}{dt}\right]$$

- Integração por Euler com período `Ts` igual ao ciclo da task (100 ms).
- **Anti-windup por integração condicional**: o integrador não avança quando a saída está saturada
  e o erro empurra para além do limite.
- Derivada sobre a medição, com filtro (não usada neste projeto).
- `Enable = FALSE` zera o controlador; `Hold = TRUE` coloca a saída no mínimo e congela o
  integrador (usado quando um intertravamento bloqueia o atuador).

---

## 7. Implementação no CLP

**Tasks** (classe Cyclic#4, ciclo de 100 ms)

| Task | Função |
|---|---|
| `SimPlanta` | Simula os dois processos com os modelos do professor. Só atua quando `DiagCpuIsARsim()` é verdadeiro, ou seja, no simulador; no CLP real não escreve em nada. |
| `Controle` | Leitura dos sensores, intertravamentos, PI de nível e de temperatura, estados e alarmes. |

**Fluxo da task `Controle` (`Cyclic.st`)**
1. Converte os valores brutos em cm e °C.
2. Lê o botão de emergência. Com emergência, o CLP zera os comandos de liga das duas malhas: depois
   de liberar o botão, o operador precisa religar as malhas pelo supervisório.
3. Lê os comandos de liga/desliga enviados pelo supervisório.
4. Avalia as condições de segurança, todas com histerese para evitar liga/desliga repetido:

   | Condição | Atua em | Libera em |
   |---|---|---|
   | Nível alto (desliga a bomba) | > 25 cm | < 24 cm |
   | Temperatura alta (desliga o aquecimento) | ≥ 50 °C | < 48 °C |
   | Nível mínimo para aquecer | ≤ 12 cm bloqueia | > 12,3 cm libera |

5. **Malha de nível:** `bombaAtiva = malhaNivel AND NOT nivelAlto`. Com a bomba ativa, habilita o
   inversor e envia a saída do PI; caso contrário desabilita o inversor e zera o comando.
6. **Malha de temperatura:**
   `aquecAtivo = malhaTemp AND permNivelTemp AND NOT tempAlta AND NOT bombaAtiva`.
   Com o aquecimento ativo, envia a saída do PI à chave estática (0–100 % → 0–20 mA).
7. Monta a palavra de estados e alarmes para o supervisório.

Os set points não são limitados no CLP de propósito: valores acima de 25 cm ou 50 °C permitem
testar os intertravamentos.

---

## 8. Comunicação CLP ↔ supervisório (OPC UA)

A comunicação usa o **servidor OPC UA do CLP** (`opc.tcp://10.0.0.3:4840`, acesso anônimo). Para
respeitar o limite de conexões/tags (o E3 em modo Demo aceita no máximo 20 tags), **apenas uma
variável é exposta**: a estrutura `::Controle:OPC`, com 8 membros. Os sinais booleanos são
empacotados em duas palavras de 32 bits, lidas e escritas no E3 pelas propriedades `Bit00`…`Bit31`
do UaTag.

| Tag (`ns=6;s=::Controle:OPC.<membro>`) | Tipo | Sentido | Conteúdo |
|---|---|---|---|
| `Sts_Nivel` | REAL | CLP → E3 | Nível [cm] |
| `Sts_Temperatura` | REAL | CLP → E3 | Temperatura [°C] |
| `Sts_MVNivel` | REAL | CLP → E3 | Saída do PI de nível (bomba) [%] |
| `Sts_MVTemp` | REAL | CLP → E3 | Saída do PI de temperatura (resistência) [%] |
| `Sts_Bits` | DWORD | CLP → E3 | Estados e alarmes (tabela abaixo) |
| `Cmd_Bits` | DWORD | E3 → CLP | Bit 0: liga malha de nível · Bit 1: liga malha de temperatura |
| `Par_SPNivel` | REAL | E3 → CLP | Set point de nível [cm] |
| `Par_SPTemp` | REAL | E3 → CLP | Set point de temperatura [°C] |

**Mapa de `Sts_Bits`**

| Bit | Significado |
|---|---|
| 0 | Malha de nível ligada |
| 1 | Malha de temperatura ligada |
| 2 | Bomba ligada |
| 3 | Aquecimento ligado |
| 4 | Nível > 12 cm (permite aquecer) |
| 5 | **Alarme:** botão de emergência acionado |
| 6 | **Alarme:** nível > 25 cm, bomba desligada |
| 7 | **Alarme:** temperatura ≥ 50 °C, aquecimento desligado |
| 8 | **Alarme:** aquecimento bloqueado por nível ≤ 12 cm |
| 9 | **Alarme:** aquecimento bloqueado porque a bomba está ligada |

---

## 9. Sistema supervisório (Elipse E3)

O supervisório (`E3/ProjetoControle.prj`) comunica com o CLP pelo driver OPC UA do E3 (objeto
`CLP`, assinatura `Assinatura`).

**Telas**
- **Visão geral:** navegação, liga/desliga geral, faixa de emergência e lista de alarmes.
- **Malha de nível:** desenho do tanque (0 a 30 cm), liga/desliga da malha, set point, nível atual,
  saída da bomba, indicadores dos limites de 12 cm e 25 cm, gráfico *Nível × Set point* e gráfico
  da saída da bomba.
- **Malha de temperatura:** termômetro (0 a 60 °C), liga/desliga da malha, set point, temperatura
  atual, saída da resistência, indicadores de bloqueio (nível, bomba, 50 °C), gráfico
  *Temperatura × Set point* e gráfico da saída da resistência.

**Alarmes** (servidor de alarmes do E3, fontes digitais ligadas aos bits de `Sts_Bits`):
`AL_Emergencia`, `AL_NivelAlto`, `AL_TempAlta`, `AL_NivelBaixoAquec` e `AL_AquecBloqBomba`.

---

## 10. Comissionamento e problemas encontrados

O projeto foi desenvolvido no Automation Studio 4.12 e testado inicialmente no simulador (ARsim)
com a task `SimPlanta`. Os testes na planta foram feitos no computador do laboratório, que tem o
**Automation Studio 4.10**, a versão que se comunica corretamente com o CLP.

| Problema | Causa | Solução / ação |
|---|---|---|
| Projeto não abria no AS 4.10 | Projeto salvo pelo AS 4.12 (cabeçalho e versões dos módulos de hardware atualizados) | Cabeçalho do projeto e versões dos módulos voltaram às da base 4.10 do professor; runtime mantido em B4.91 |
| Transfer iria para o simulador | Parâmetro `Simulation = 1` na CPU (usado nos testes com ARsim) | Parâmetro removido |
| *"A connection via ANSL is needed to execute Transfer"* | O AS 4.10 estava conectado ao CLP pelo protocolo INA | Conexão refeita em *Online → Settings* usando ANSL |
| Processo sempre em emergência | O código supunha botão NF, mas o contato lido pelo CLP é verdadeiro quando o botão está acionado | Lógica ajustada para `emergencia := gDI_Emergencia` |
| Água continua saindo com o PI de nível em 0 % | O mínimo de 11000 contagens (≈ 3,36 V) já faz a bomba vencer a coluna d'água; o modelo prevê ~8,6 cm de nível em regime com essa tensão | Reduzir a constante `AO_BOMBA_MIN` (em `Variables.var`) até a tensão em que a bomba realmente para (no código deste repositório ela permanece em 11000) |
| Gráficos de set point e de saída sem valores no E3 | Penas com `ScanValue = 0`: só registram ponto quando o valor muda, e set point e saída ficam constantes por longos períodos | `ScanValue` = 1000 ms e `UseTimeStamp` = False nas penas |
| Temperatura lida errada (−17 °C com aquecimento desligado e ~150 °C ao ligar) | Os dois valores correspondem aos extremos da entrada (abaixo de 4 mA e fundo de escala, 32767 → 149,6 °C), e a leitura acompanhava o acionamento, não a dinâmica lenta do processo: o canal não estava recebendo o sinal do sensor | Verificação no Watch e no I/O Mapping do valor bruto de cada canal, da fiação do transmissor e do canal configurado (`AnalogInput01`, 4–20 mA) |

**Roteiro de testes usado**
1. Com a planta parada, conferir no Watch as entradas digitais (`gDI_Emergencia`) e as leituras
   brutas de nível e temperatura.
2. Acionar e liberar a emergência e verificar o bit 5 de `Sts_Bits` e o alarme no E3.
3. Conectar o E3 e conferir leituras, escrita de set point e liga/desliga.
4. Malha de nível com set point baixo; depois testar o desligamento acima de 25 cm.
5. Malha de temperatura com a bomba desligada e nível acima de 12 cm; testar os bloqueios por nível,
   por bomba ligada e por 50 °C.

---

## 11. Como executar

**CLP (Automation Studio 4.10)**
1. Abrir `planta_LCPIC.apj`.
2. Configurar o PC na rede `10.0.0.x` (o CLP está em `10.0.0.3`).
3. *Online → Settings*: usar uma conexão **ANSL** com o CLP.
4. Compilar (*Build*) e transferir (*Project → Transfer*).

**Simulação (sem a planta):** ativar a simulação da CPU (ARsim). A task `SimPlanta` passa a
calcular nível e temperatura com os modelos do professor; o campo `SIM.Acel` acelera o tempo da
planta (1 a 100×) e `SIM.Emergencia` simula o botão.

**Supervisório (Elipse E3 6.9)**
1. Abrir `E3/ProjetoControle.dom` no E3 Studio.
2. No driver OPC UA (`CLP`), conferir o endpoint `opc.tcp://10.0.0.3:4840`
   (ou `opc.tcp://127.0.0.1:4840` para o ARsim).
3. Executar o domínio.

---

## 12. Conclusão

O sistema implementado atende aos requisitos da proposta: as duas malhas são controladas por PI
sintonizados pelo método SIMC a partir dos modelos da planta, todas as condições de segurança são
garantidas no CLP (independentemente do supervisório) e o Elipse E3 permite ligar e desligar as
malhas, alterar os set points, acompanhar as variáveis em gráficos e visualizar os alarmes.

Para respeitar o limite de conexão, a interface foi reduzida a uma única estrutura OPC UA de
8 tags, com os sinais booleanos empacotados em bits. O simulador da planta dentro do próprio projeto
permitiu testar a lógica e o supervisório antes do acesso ao laboratório, e o comissionamento
mostrou a importância de conferir na planta real as hipóteses de projeto: o tipo de contato da
emergência, a zona morta da bomba, a leitura dos sensores e a compatibilidade de versões das
ferramentas.

---

## 13. Referências

- Proposta do trabalho final de ECAC08 e *Modelos dos processos da planta do LCPIC* (material da
  disciplina).
- SKOGESTAD, S. *Simple analytic rules for model reduction and PID controller tuning*. Journal of
  Process Control, v. 13, 2003.
- B&R Industrial Automation. *Automation Studio Help* – X20CP0483, X20CM8281, OPC UA.
- Elipse Software. *Manual do Usuário do Elipse E3* – E3Chart, Driver OPC UA, Alarmes.

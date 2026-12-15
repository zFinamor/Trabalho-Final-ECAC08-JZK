
FUNCTION_BLOCK FB_PID (*Controlador PID discreto - forma ISA (ideal), derivada na medicao com filtro, anti-windup por integracao condicional*)
	VAR_INPUT
		Enable : BOOL; (*FALSE = saida em OutMin e estados zerados*)
		Hold : BOOL; (*TRUE = saida em OutMin, integrador congelado (pausa por intertravamento)*)
		SP : REAL; (*Set point (unidade de engenharia)*)
		PV : REAL; (*Variavel de processo (unidade de engenharia)*)
		Kp : REAL; (*Ganho proporcional (% / unidade de engenharia)*)
		Ti : REAL; (*Tempo integral [s] (0 = sem acao integral)*)
		Td : REAL; (*Tempo derivativo [s] (0 = sem acao derivativa)*)
		N : REAL; (*Fator do filtro derivativo (tipico 8..20; <=0 usa 10)*)
		OutMin : REAL; (*Limite inferior da saida (%)*)
		OutMax : REAL; (*Limite superior da saida (%)*)
		Ts : REAL; (*Periodo de amostragem [s] (= tempo de ciclo da task)*)
	END_VAR
	VAR_OUTPUT
		Out : REAL; (*Saida do controlador (%)*)
		Error : REAL; (*Erro SP - PV*)
		P : REAL; (*Parcela proporcional*)
		I : REAL; (*Parcela integral*)
		D : REAL; (*Parcela derivativa*)
		Saturated : BOOL; (*Saida limitada em OutMin/OutMax*)
	END_VAR
	VAR
		pvPrev : REAL;
		initDone : BOOL;
	END_VAR
END_FUNCTION_BLOCK

FUNCTION BitGet : BOOL (*Le o bit 'Bit' (0..31) de uma palavra de 32 bits*)
	VAR_INPUT
		Palavra : DWORD;
		Bit : USINT;
	END_VAR
END_FUNCTION

FUNCTION BitSet : DWORD (*Retorna a palavra com o bit 'Bit' (0..31) igual a 'Valor'*)
	VAR_INPUT
		Palavra : DWORD;
		Bit : USINT;
		Valor : BOOL;
	END_VAR
END_FUNCTION

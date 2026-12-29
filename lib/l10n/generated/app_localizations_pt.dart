// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get adapterErrorActivityAlert => 'Alerta de atividade no barramento.';

  @override
  String get adapterErrorBufferFull => 'O buffer do adaptador estourou.';

  @override
  String get adapterErrorBus =>
      'Erro no barramento; a fiação pode ser a causa.';

  @override
  String get adapterErrorBusBusy => 'O barramento está ocupado.';

  @override
  String get adapterErrorBusInit => 'Falha na inicialização do barramento.';

  @override
  String get adapterErrorCan => 'Erro no barramento CAN.';

  @override
  String get adapterErrorData => 'Os dados que chegaram não estão corretos.';

  @override
  String get adapterErrorFeedback => 'Erro de realimentação do sinal.';

  @override
  String get adapterErrorInternal => 'Erro interno do adaptador.';

  @override
  String get adapterErrorLowPowerAlert =>
      'O adaptador está prestes a entrar em modo de baixo consumo.';

  @override
  String get adapterErrorLowVoltageReset =>
      'A baixa tensão reiniciou o adaptador.';

  @override
  String get adapterErrorNoData =>
      'Nenhuma resposta chegou — pode ser silêncio temporário, ou o veículo pode não oferecer suporte a isso.';

  @override
  String get adapterErrorStopped => 'A transferência foi interrompida.';

  @override
  String get adapterErrorUnableToConnect =>
      'Não é possível alcançar a ECU. Verifique se a ignição está ligada.';

  @override
  String get adapterErrorUnknownCommand =>
      'O adaptador não oferece suporte a este comando.';

  @override
  String get appTagline => 'Telemetria veicular ao vivo';

  @override
  String get appTitle => 'Telltale';

  @override
  String get appearanceSectionTitle => 'Aparência';

  @override
  String get connectActivityAbortingPreviousConnection =>
      'Encerrando a conexão anterior, um momento…';

  @override
  String get connectAnswerBleWithClassic =>
      'Escolha Bluetooth LE. Não precisa emparelhar antes — busque dentro do app. Mesmo que apareça na lista de emparelhamento Bluetooth do sistema, não emparelhe; esse caminho não funciona. Se a busca não encontrar nada, o 4.0 na caixa era só a especificação do chip — nesse caso, use o Bluetooth Classic.';

  @override
  String get connectAnswerBleWithoutClassic =>
      'Escolha Bluetooth LE. Não precisa emparelhar antes — busque dentro do app. Mesmo que apareça na lista de emparelhamento Bluetooth do sistema, não emparelhe; esse caminho não funciona. Se a busca não encontrar nada, verifique se o adaptador tem energia ou tente usar Wi‑Fi; este host não oferece Bluetooth Classic.';

  @override
  String get connectAnswerClassic =>
      'Escolha Bluetooth Classic. Emparelhe nas configurações do sistema primeiro; o app não pode emparelhar por você. O código costuma ser 1234 ou 0000.';

  @override
  String get connectAnswerWifiDesktop =>
      'Escolha Wi-Fi. Conecte este dispositivo a essa rede primeiro, depois volte e informe o endereço.';

  @override
  String get connectAnswerWifiPhone =>
      'Escolha Wi-Fi. Entre nessa rede no telefone primeiro, depois volte e informe o endereço.';

  @override
  String get connectBleBody =>
      'Um adaptador BLE não precisa ser emparelhado antes. Busque e escolha o dispositivo — nomes comuns são OBDII, V-LINK, Vgate ou IOS-Vlink.';

  @override
  String connectBleEmptyScan(String next) {
    return 'A busca terminou sem encontrar um adaptador BLE. Verifique nesta ordem: se a luz do adaptador está acesa — a maioria das tomadas OBD só tem energia com a ignição em ON; depois o alcance, então sente-se no carro antes de buscar. $next Um adaptador BLE não precisa — e não deve — ser emparelhado nas configurações do sistema; esse caminho não funciona.';
  }

  @override
  String get connectBleEmptyScanNextClassic =>
      'Por último, confira a especificação na caixa: se indicar 2.0 ou 3.0, trata-se de Bluetooth Classic, que nunca aparece nesta lista; nesse caso, use a opção Bluetooth Classic acima.';

  @override
  String get connectBleEmptyScanNextWifi =>
      'Por último, confira a especificação na caixa: se indicar 2.0/3.0, ou só Wi‑Fi, tente usar Wi‑Fi (este host não oferece Bluetooth Classic).';

  @override
  String get connectBlePermissionDeniedForever =>
      'A permissão de Bluetooth foi negada permanentemente. O sistema não vai pedir de novo, então ative-a nas configurações do app.';

  @override
  String get connectBlePermissionNeeded =>
      'É necessária permissão de Bluetooth para buscar.';

  @override
  String get connectBleScan => 'Buscar dispositivos BLE';

  @override
  String get connectBleScanning => 'Buscando…';

  @override
  String get connectBleUnavailableHost =>
      'Bluetooth LE ainda não está disponível neste host';

  @override
  String get connectBluetoothOff =>
      'O Bluetooth está desligado. Ligue o Bluetooth nas configurações do sistema primeiro.';

  @override
  String get connectBluetoothPermissionDeniedForever =>
      'A permissão de Bluetooth foi negada permanentemente. Ative-a nas configurações do sistema e tente de novo.';

  @override
  String get connectBluetoothPermissionNeededForPairedList =>
      'É necessária permissão de Bluetooth para listar adaptadores emparelhados.';

  @override
  String get connectBody =>
      'Conecte um adaptador ELM327 e ligue a ignição, ou use o simulador embutido.';

  @override
  String get connectCancel => 'Cancelar';

  @override
  String get connectClassicEmptyLinuxPort =>
      'Nenhuma porta serial Bluetooth (/dev/rfcomm*) encontrada. Emparelhe o ELM327 com o BlueZ primeiro, depois crie um TTY RFCOMM com rfcomm bind (ou equivalente) e tente de novo.';

  @override
  String get connectClassicEmptyPaired =>
      'Nenhum adaptador emparelhado encontrado. Emparelhe-o nas configurações de Bluetooth do sistema primeiro (o código da maioria dos ELM327 é 1234 ou 0000).';

  @override
  String get connectClassicEmptyWindowsPort =>
      'Nenhuma porta serial Bluetooth (COMx) encontrada. Emparelhe o ELM327 nas configurações de Bluetooth do Windows primeiro e verifique se o Gerenciador de Dispositivos mostra “Standard Serial over Bluetooth link”.';

  @override
  String get connectClassicListLinuxPort =>
      'Esta lista mostra as portas seriais Bluetooth que o BlueZ vinculou (/dev/rfcomm* ou equivalente). Uma lista vazia significa que o sistema ainda não criou um nó RFCOMM, e não que o app esteja com problema.';

  @override
  String get connectClassicListPaired =>
      'Esta lista mostra todos os dispositivos emparelhados com o sistema — fones e caixas de som incluídos, com os que parecem adaptadores primeiro. Se escolher o errado, toque em Cancelar em vez de esperar falhar; você pode escolher outro na hora.';

  @override
  String get connectClassicListWindowsPort =>
      'Esta lista mostra as portas COM associadas ao Bluetooth (“Standard Serial over Bluetooth link”). Uma lista vazia significa que o sistema ainda não criou uma porta serial virtual, e não que o app esteja com problema.';

  @override
  String get connectClassicUnavailableHost =>
      'Bluetooth Classic (SPP) está disponível atualmente no Android, macOS (IOBluetooth RFCOMM), Windows (COM) e Linux (/dev/rfcomm*)';

  @override
  String get connectClassicUnavailableIos =>
      'O iOS não abre Bluetooth SPP para apps de terceiros';

  @override
  String get connectConnect => 'Conectar';

  @override
  String get connectDemoBody =>
      'Simula um motor 2.0 L turbo de quatro cilindros em ciclos de marcha lenta, aceleração, cruzeiro e desaceleração, com sinais que permanecem fisicamente relacionados entre si (a rotação cai numa troca de marcha enquanto a velocidade do veículo continua subindo). Códigos de falha, leituras de VIN e consultas em lote fastMode funcionam por completo.';

  @override
  String get connectDemoStart => 'Iniciar o simulador';

  @override
  String get connectHandshakeTitle => 'Inicialização ELM327';

  @override
  String get connectHandshakeTitleLastAttempt =>
      'Inicialização ELM327 (última tentativa)';

  @override
  String get connectHeadline => 'Escolha uma conexão';

  @override
  String get connectIssueAdapterAcceptedThenSilent =>
      'O adaptador aceitou a conexão, mas não respondeu a tempo. Em geral ainda não tem energia — a maioria das tomadas OBD só alimenta com a ignição ligada — ou outro app já está conectado a ele; nesse caso feche o outro e tente de novo.';

  @override
  String connectIssueAdapterSilentOnReset(String command) {
    return 'O adaptador não respondeu ao comando de reinício ($command). Este dispositivo pode não ser um adaptador ELM327, ou a conexão pode ter ido para o dispositivo errado.';
  }

  @override
  String get connectIssueAdapterStoppedResponding =>
      'O adaptador parou de responder e a conexão foi encerrada.';

  @override
  String get connectIssueConnectionSetupFailed =>
      'A conexão falhou enquanto estava sendo estabelecida. Verifique se o adaptador tem energia e está por perto, depois tente de novo. O erro completo fica no registro abaixo.';

  @override
  String get connectIssueHandshakeIncomplete =>
      'A inicialização não foi bem-sucedida. O adaptador pode não ser compatível.';

  @override
  String connectIssueHandshakeStepFailed(String command, String reason) {
    return 'A inicialização falhou em $command ($reason). Verifique se o adaptador está bem encaixado e se a ignição do veículo está ligada.';
  }

  @override
  String get connectIssuePreviousConnectionStillAborting =>
      'A conexão anterior ainda está sendo encerrada e o adaptador ainda não foi liberado. Espere alguns segundos e tente de novo.';

  @override
  String get connectLastAdapterConnect => 'Conectar agora';

  @override
  String get connectLastAdapterForget => 'Esquecer';

  @override
  String get connectLastAdapterTitle => 'Último adaptador usado';

  @override
  String get connectOpenAppSettings => 'Abrir configurações do app';

  @override
  String get connectOpenSystemSettings => 'Abrir configurações do sistema';

  @override
  String get connectOpeningConnection => 'Abrindo a conexão…';

  @override
  String get connectPairedPill => 'Emparelhado';

  @override
  String get connectQuestionBle =>
      'A caixa, o anúncio da loja ou o nome do dispositivo diz BLE, 4.0 ou 5.0?';

  @override
  String get connectQuestionClassic =>
      'Nenhum dos dois — um mais antigo, com 2.0 ou 3.0 impresso na caixa?';

  @override
  String get connectQuestionWifiDesktop =>
      'Há uma rede nova na lista de Wi-Fi do sistema (algo como V-LINK ou WiFi_OBDII)?';

  @override
  String get connectQuestionWifiPhone =>
      'Há uma rede nova na lista de Wi-Fi do telefone (algo como V-LINK ou WiFi_OBDII)?';

  @override
  String get connectSearchAgain => 'Buscar de novo';

  @override
  String connectSignalStrength(int bars, int total) {
    return 'Intensidade do sinal $bars/$total';
  }

  @override
  String get connectTranscriptKept =>
      'A transcrição completa desta tentativa foi guardada. Trazer isso de volta ajuda mais do que uma mensagem de uma linha.';

  @override
  String get connectTransportBleDescription =>
      'GATT UART — um adaptador mais recente de baixo consumo';

  @override
  String get connectTransportBleTitle => 'Bluetooth LE';

  @override
  String get connectTransportClassicDescription =>
      'RFCOMM / SPP — o ELM327 de entrada mais comum';

  @override
  String get connectTransportClassicTitle => 'Bluetooth Classic';

  @override
  String get connectTransportDemoDescription =>
      'Uma ECU simulada embutida — o app inteiro sem hardware';

  @override
  String get connectTransportDemoTitle => 'Simulador Demo';

  @override
  String get connectTransportWifiDescription =>
      'Uma porta TCP, em geral 192.168.0.10:35000';

  @override
  String get connectTransportWifiTitle => 'Wi-Fi';

  @override
  String get connectWhichIntro =>
      'Não se preocupe com as palavras SPP e GATT. Oriente-se pelo que o adaptador faz depois de plugado:';

  @override
  String get connectWhichNoteGuessing =>
      'Errar o palpite não custa nada — se não conectar, volte e tente outro. Se estiver realmente travado, use o simulador Demo no final para confirmar que o próprio app está funcionando.';

  @override
  String get connectWhichNoteIos =>
      'Um iPhone só pode usar Wi-Fi ou BLE — um ELM327 Bluetooth comum não funciona de jeito nenhum no iOS. Isso é um limite do sistema operacional, e nenhum outro app contorna.';

  @override
  String get connectWhichTitle => 'Não tem certeza de qual escolher?';

  @override
  String get connectWifiHostLabel => 'Endereço IP';

  @override
  String get connectWifiHostRequired => 'Informe o endereço IP do adaptador.';

  @override
  String get connectWifiInstructionsDesktop =>
      'Primeiro, conecte este computador ao ponto de acesso Wi-Fi transmitido pelo adaptador e depois informe o endereço. Se o sistema avisar que a rede não tem acesso à internet, escolha permanecer nela. Sistemas desktop em geral tratam o ponto de acesso como rota padrão; a vinculação de rota Wi-Fi do Android não é necessária.';

  @override
  String get connectWifiInstructionsPhone =>
      'Primeiro, conecte o telefone ao ponto de acesso Wi-Fi transmitido pelo adaptador e depois informe o endereço. Se o sistema perguntar se deseja permanecer numa rede Wi-Fi sem acesso à internet, escolha permanecer nela. No Android, o Telltale tenta manter o tráfego vinculado à rota Wi-Fi enquanto estiver conectado, para que os dados móveis não desviem esse tráfego.';

  @override
  String connectWifiPortInvalid(String value, int min, int max) {
    return '“$value” não é uma porta válida. O intervalo é $min–$max.';
  }

  @override
  String get connectWifiPortLabel => 'Porta';

  @override
  String connectWifiPortRequired(int port) {
    return 'Informe a porta (a maioria dos adaptadores usa $port).';
  }

  @override
  String get dashboardBatchedPolling => 'Varredura em lote';

  @override
  String get dashboardBatchingEnabled => 'Agrupamento ativado';

  @override
  String get dashboardChoosePids => 'Escolher PIDs';

  @override
  String get dashboardEmptyBody =>
      'Escolha os sinais que quer acompanhar na página de PID e eles aparecerão aqui.';

  @override
  String get dashboardEmptyTitle => 'O painel está vazio';

  @override
  String get dashboardGenericObd => 'OBD genérico';

  @override
  String get dashboardLocalRecordings => 'Gravações locais';

  @override
  String get dashboardNotConnected => 'Não conectado';

  @override
  String get dashboardPollingModeHelpAction => 'Sobre o modo de varredura';

  @override
  String get dashboardPollingModeHelpBatching =>
      'Agrupamento ativado significa que o Telltale pode agrupar pedidos de PID numa única troca, para reduzir o número de idas e voltas: tentativas agrupadas são permitidas e nada desativou o agrupamento. Ainda é permissão, não medição, porque o fato de uma troca agrupar ou não algum pedido também depende de quais PIDs o veículo confirmou e de quantos estão na fila.';

  @override
  String get dashboardPollingModeHelpObserved =>
      'Varredura em lote significa que um comando Mode 01 nesta conexão de fato levou mais de um PID. É um registro dessa troca, não uma promessa de que a próxima agrupará pedidos, e não uma afirmação sobre vazão.';

  @override
  String get dashboardPollingModeHelpRate =>
      'PIDs/s é uma taxa observada no último segundo, não uma promessa sobre latência, atualidade ou precisão. Ela muda com o adaptador, o barramento, a ECU, os PIDs que você selecionou, o tamanho de cada resposta e quaisquer erros.';

  @override
  String get dashboardPollingModeHelpSingle =>
      'Modo de pedido único significa que cada PID Mode 01 é lido individualmente. O Telltale usa esse modo quando o barramento não aceita pedidos agrupados de jeito nenhum, o que vale para todo veículo que não é CAN; enquanto nenhum bloco de suporte respondeu ainda, porque agrupar PIDs que o veículo não confirmou é o que faz a resposta voltar incompleta; e depois que um pedido agrupado não volta em um formato que possa ser separado de novo, seja por vir truncado, ser recusado porque o adaptador reportou buffer cheio ou ficar sem resposta. As leituras continuam atualizando e, por si só, isso não é uma falha de conexão.';

  @override
  String get dashboardPollingModeHelpTitle => 'Modo de varredura';

  @override
  String get dashboardSingleRequestMode => 'Modo de pedido único';

  @override
  String get dashboardVinRead => 'VIN lido';

  @override
  String get dashboardWorkspaceGauges => 'Medidores';

  @override
  String get dashboardWorkspaceTrends => 'Tendências';

  @override
  String get datumBadgeCommunityDecode => 'Decodificação da comunidade';

  @override
  String get datumBadgeDemo => 'Simulado';

  @override
  String get datumBadgeEstimated => 'Estimado';

  @override
  String get datumBadgeExperimental => 'Experimental';

  @override
  String get datumBadgeFieldVerified => 'Verificado em campo';

  @override
  String get datumBadgeInvalid => 'Inválido';

  @override
  String get datumBadgeJustUpdated => 'Recém-atualizado';

  @override
  String get datumBadgeOutOfReferenceRange => 'Fora da faixa';

  @override
  String get datumBadgePartial => 'Parcial';

  @override
  String get datumBadgeStale => 'Desatualizado';

  @override
  String get datumBadgeTentativeDecode => 'Decodificação provisória';

  @override
  String get datumBadgeUnverified => 'Não verificado';

  @override
  String get datumBadgeUnverifiedOnThisVehicle =>
      'Não verificado neste veículo';

  @override
  String get datumBadgeUserSupplied => 'Fornecido pelo usuário';

  @override
  String get datumGapModelYearUnknown => 'Ano do modelo desconhecido';

  @override
  String get datumGapNoCatalogMatch => 'Sem correspondência no catálogo';

  @override
  String get datumGapVinNotRead => 'VIN não lido';

  @override
  String get datumNextStepEstimateOnly =>
      'Isso afeta só a estimativa; as outras leituras ainda valem.';

  @override
  String get datumNextStepGenericObd =>
      'Você pode seguir com OBD genérico, ou escolher o veículo manualmente e preencher os parâmetros.';

  @override
  String get datumNextStepOtherReadings =>
      'A falha afeta só este item; as outras leituras ainda valem.';

  @override
  String get datumNextStepRawOnly =>
      'A resposta bruta e o erro podem ser inspecionados; nenhum dos dois pode ser lido como um valor normal.';

  @override
  String get datumReasonAssumptionsUnconfirmed =>
      'As premissas não estão confirmadas; ainda assim uma estimativa é exibida.';

  @override
  String get datumReasonBusError => 'Erro no barramento.';

  @override
  String get datumReasonFormulaError => 'Erro na fórmula.';

  @override
  String get datumReasonFuelEstimateMissingInputs =>
      'A estimativa de consumo de combustível está sem um dado de entrada necessário.';

  @override
  String get datumReasonHeaderNotOnThisBus =>
      'O cabeçalho não corresponde ao barramento que este veículo usa.';

  @override
  String get datumReasonHorsepowerEstimateMissingInputs =>
      'A estimativa de potência está sem um dado de entrada necessário.';

  @override
  String get datumReasonMalformedPacket =>
      'Pacote malformado; só a resposta bruta pode ser inspecionada.';

  @override
  String get datumReasonNoAnswer =>
      'Sem resposta — o app tenta de novo em cerca de um minuto.';

  @override
  String get datumReasonNoReadingYet => 'Ainda sem leitura.';

  @override
  String get datumReasonNonFiniteValue => 'Não é um número finito.';

  @override
  String get datumReasonOutOfReferenceRangeKept =>
      'Fora da faixa de referência usual; mantido como foi lido.';

  @override
  String get datumReasonPidUnsupported =>
      'Este veículo não oferece suporte a este PID.';

  @override
  String get datumReasonUnsafeService =>
      'Este serviço não é uma consulta somente leitura.';

  @override
  String get datumReasonUnsafeServiceStopped =>
      'Este serviço não é uma consulta somente leitura, então não foi enviado.';

  @override
  String get datumStatusAssumptions => 'Premissas';

  @override
  String get datumStatusClose => 'Fechar';

  @override
  String get datumStatusFollowsData => 'O status segue os dados';

  @override
  String get datumStatusDetailsHint =>
      'Toque para ver detalhes do status dos dados';

  @override
  String get datumStatusUnverifiedExplanation =>
      'Não verificado significa que nenhuma comparação em veículo real para este decodificador no seu veículo está documentada aqui. Não significa que a leitura está errada, e não certifica a precisão. Atualidade e falhas são mostradas à parte.';

  @override
  String get datumStatusFormula => 'Fórmula';

  @override
  String get derivedAirflow => 'Fluxo de ar';

  @override
  String get derivedEcuFuelTitle => 'Dados de combustível da ECU';

  @override
  String get derivedEcuReported => 'Reportado pela ECU';

  @override
  String get derivedEngineHorsepower => 'Potência do motor';

  @override
  String get derivedEstimatedFuelTitle => 'Consumo de combustível estimado';

  @override
  String get derivedEstimatesDetailsTitle =>
      'Fórmulas e premissas das estimativas';

  @override
  String get derivedEstimatesTitle => 'Valores estimados';

  @override
  String get derivedFuelUse => 'Consumo';

  @override
  String get derivedTorque => 'Torque';

  @override
  String get derivedUnavailableMessage =>
      'A potência só pode ser estimada quando chegarem dados de velocidade do veículo e aceleração';

  @override
  String dtcBothSilentDetail(Object mode) {
    return 'O veículo não respondeu à consulta Mode $mode, e o Mode 03 também não respondeu — então não dá para saber se o veículo não oferece suporte ou se apenas não foi lido nesta conexão.';
  }

  @override
  String dtcCategoryFault(Object category) {
    return 'Uma falha relacionada a $category';
  }

  @override
  String get dtcClear => 'Limpar';

  @override
  String get dtcClearCancel => 'Cancelar';

  @override
  String get dtcClearConfirm => 'Limpar mesmo';

  @override
  String get dtcClearDialogBody =>
      'Isso limpa os códigos de falha armazenados e pendentes e desliga a luz de falha, e também reinicia a prontidão de emissões — o veículo precisa completar de novo uma rodada inteira de autodiagnóstico antes de poder passar numa inspeção. Códigos de falha permanentes (Mode 0A) não podem ser limpos.';

  @override
  String get dtcClearDialogFrameUnread =>
      'Este escaneamento não leu um quadro congelado — isso não significa que o veículo não tenha nenhum. Escaneie de novo primeiro e só então decida se vai limpar.';

  @override
  String dtcClearDialogFrames(Object codes) {
    return 'O quadro congelado de $codes vai junto — o registro inteiro de rotação do motor, temperatura do líquido de arrefecimento e carga no momento em que a falha ocorreu — e não pode ser lido de novo até a falha acontecer outra vez.';
  }

  @override
  String get dtcClearDialogTitle => 'Limpar códigos de falha?';

  @override
  String dtcClearDialogUnanswered(int count, Object categories) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categorias nesta varredura não responderam por completo',
      one: 'Uma categoria nesta varredura não respondeu por completo',
    );
    return '$_temp0 ($categories), então pode haver códigos de falha que você ainda não viu. Depois de limpar, eles nunca mais poderão ser lidos.';
  }

  @override
  String get dtcClearCancelledBeforeSend =>
      'A limpeza foi cancelada antes de qualquer comando sair do app. Escaneie de novo e tente outra vez se ainda quiser limpar.';

  @override
  String get dtcClearConfirmed => 'O comando de limpeza foi enviado.';

  @override
  String get dtcClearFailureDoNotRepeat =>
      'Uma limpeza pode já ter chegado ao veículo. Não envie outra — uma segunda limpeza global pode reiniciar a prontidão de emissões num controlador que pode já ter limpo. Escaneie de novo para ver o que restou.';

  @override
  String get dtcClearFailureGeneric =>
      'A limpeza não terminou. Escaneie de novo para ver os códigos atuais antes de decidir se tenta outra vez.';

  @override
  String get dtcClearNotAccepted =>
      'A limpeza falhou; nenhum controlador aceitou o comando. Você pode tentar de novo.';

  @override
  String get dtcClearPartiallyConfirmed =>
      'Pelo menos um controlador reportou que a limpeza terminou, e o restante não pôde ser confirmado. Não envie outra limpeza — repetir reinicia a prontidão de emissões em controladores que já terminaram. Escaneie de novo para ver o resultado.';

  @override
  String get dtcClearPreviousConnectionUnconfirmed =>
      'Uma conexão anterior enviou uma limpeza cujo resultado não foi confirmado. Escaneie de novo primeiro, veja quais códigos restam, depois decida se limpa.';

  @override
  String get dtcClearRescanSettled =>
      'A limpeza anterior não pôde ser confirmada por completo. O que segue é o estado real depois desta nova varredura.';

  @override
  String get dtcClearSentUnconfirmed =>
      'O comando de limpeza foi enviado, mas a resposta foi danificada no trânsito, então não se sabe se o veículo limpou. Escaneie de novo para verificar; não envie outra limpeza — se já tiver funcionado, repetir reinicia a prontidão de emissões.';

  @override
  String get dtcClearTimeout =>
      'Nada respondeu depois que a limpeza foi enviada, então não se sabe se o veículo limpou. Escaneie de novo para verificar. Não envie outra limpeza às cegas.';

  @override
  String get dtcClearUnexpected =>
      'A limpeza falhou, então não se sabe se o veículo limpou. Escaneie de novo para verificar. Não envie outra limpeza às cegas.';

  @override
  String get dtcClearing => 'Limpando…';

  @override
  String get dtcScanDisconnectedMidScan =>
      'A conexão caiu durante a varredura, então esta varredura não terminou.';

  @override
  String get dtcScanInterrupted =>
      'A varredura foi interrompida (o app pode ter ido para segundo plano, ou a conexão mudou) e não obteve um resultado completo. Escaneie de novo.';

  @override
  String get dtcCompleteCleanBody =>
      'Isso significa que todos os controladores que responderam informaram não haver códigos de falha. Não significa que todos os módulos do veículo tenham sido consultados.';

  @override
  String get dtcCompleteCleanTitle =>
      'Nenhum dos controladores que responderam reportou um código de falha.';

  @override
  String dtcControllerLabel(Object controller) {
    return 'Controlador $controller';
  }

  @override
  String get dtcDismiss => 'Dispensar';

  @override
  String dtcFreezeFrameBody(Object code) {
    return 'Os valores que este controlador registrou no instante em que $code foi confirmado. Limpar códigos de falha destrói este registro junto.';
  }

  @override
  String get dtcFreezeFrameContentsUnknown =>
      'Este controlador tem um quadro congelado, mas não respondeu à consulta perguntando quais itens estão nele, então o conteúdo não pôde ser lido. Uma nova varredura pode funcionar.';

  @override
  String get dtcFreezeFrameNothingDecodable =>
      'Este controlador tem um quadro congelado, mas nenhum dos itens nele é dos que este app consegue decodificar.';

  @override
  String get dtcFreezeFrameTitle => 'O veículo no momento da falha';

  @override
  String dtcFreezeFrameUndecodable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Mais $count itens neste quadro congelado não têm fórmula de conversão neste app, então não estão listados.',
      one: 'Mais um item neste quadro congelado não tem fórmula de conversão neste app, então não está listado.',
    );
    return '$_temp0';
  }

  @override
  String dtcFreezeFrameUnreadItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count itens não voltaram desta vez (pode não ter havido tempo suficiente, ou o controlador não respondeu). Uma nova varredura pode lê-los.',
      one: 'Um item não voltou desta vez (pode não ter havido tempo suficiente, ou o controlador não respondeu). Uma nova varredura pode lê-lo.',
    );
    return '$_temp0';
  }

  @override
  String get dtcFreezeFrameUnreadPanel =>
      'Este escaneamento não leu um quadro congelado — isso não significa que o veículo não tenha nenhum. Escaneie de novo primeiro e só então decida se vai limpar os códigos de falha, porque limpar destrói permanentemente o registro do momento da falha. Se todos os escaneamentos forem iguais, este veículo pode não fornecer um.';

  @override
  String dtcGroupHeader(Object label, Object mode, int count) {
    return '$label (Mode $mode) · $count';
  }

  @override
  String get dtcHeadline => 'Códigos de falha';

  @override
  String get dtcListSeparator => ', ';

  @override
  String get dtcManufacturerSpecific =>
      'Código específico do fabricante — consulte o manual de serviço deste veículo';

  @override
  String get dtcMilOff => 'A luz de falha não está acesa';

  @override
  String get dtcMilOn => 'A luz de falha está acesa';

  @override
  String get dtcMonitorBoostPressure => 'Pressão de sobrealimentação';

  @override
  String get dtcMonitorCatalyst => 'Catalisador';

  @override
  String get dtcMonitorComponents => 'Monitor de componentes';

  @override
  String get dtcMonitorEgr => 'Sistema EGR / VVT';

  @override
  String get dtcMonitorEvaporative => 'Sistema evaporativo';

  @override
  String get dtcMonitorExhaustSensor => 'Sensor de escape';

  @override
  String get dtcMonitorFuelSystem => 'Sistema de combustível';

  @override
  String get dtcMonitorGasolineParticulateFilter =>
      'Filtro de partículas de gasolina (GPF)';

  @override
  String get dtcMonitorHeatedCatalyst => 'Catalisador aquecido';

  @override
  String get dtcMonitorMisfire => 'Falha de ignição';

  @override
  String get dtcMonitorNmhcCatalyst => 'Catalisador NMHC';

  @override
  String get dtcMonitorNoxAftertreatment => 'Pós-tratamento NOx / SCR';

  @override
  String get dtcMonitorOxygenSensor => 'Sensor de oxigênio';

  @override
  String get dtcMonitorOxygenSensorHeater => 'Aquecedor do sensor de oxigênio';

  @override
  String get dtcMonitorParticulateFilter => 'Filtro de partículas';

  @override
  String get dtcMonitorSecondaryAir => 'Sistema de ar secundário';

  @override
  String dtcNoDescriptionForSubsystem(Object subsystem) {
    return '$subsystem — este app não tem descrição detalhada para este código';
  }

  @override
  String get dtcNotConnectedBody =>
      'Para ler códigos de falha, é preciso um adaptador ELM327 conectado ou o simulador em execução.';

  @override
  String get dtcNotConnectedTitle => 'Não conectado';

  @override
  String get dtcNotScanned => 'Ainda não escaneado';

  @override
  String dtcPartialCleanOptionalGaps(int count, Object controllers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count controladores',
      one: 'Um controlador',
    );
    return 'As três categorias foram consultadas até o fim. $_temp0 ($controllers): nenhum implementa códigos de falha pendentes nem permanentes — isso é normal em muitos veículos e também impede declarar que este veículo não tem falhas.';
  }

  @override
  String get dtcPartialCleanTitle =>
      'As categorias que responderam não reportaram códigos de falha.';

  @override
  String dtcPartialCleanUnanswered(Object categories) {
    return '$categories não responderam, então o estado delas não pode ser confirmado — isso não é o mesmo que o veículo não ter problema.';
  }

  @override
  String dtcPartialCodesRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count códigos de falha foram lidos',
      one: 'Um código de falha foi lido',
    );
    return '$_temp0 antes de esta categoria parar, mas a cobertura está incompleta:';
  }

  @override
  String dtcPartiallyAnsweredDetail(Object message) {
    return 'Só alguns controladores nesta categoria responderam e o restante não respondeu, então isso não pode valer como resultado para o veículo inteiro. $message';
  }

  @override
  String get dtcReadFailed => 'Leitura falhou';

  @override
  String dtcReadFailureDetail(Object label, Object mode, Object message) {
    return '$label (Mode $mode): $message';
  }

  @override
  String get dtcReadinessAllComplete =>
      'Todo monitor de prontidão pelo qual este controlador é responsável está completo.';

  @override
  String dtcReadinessIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count monitores ainda estão incompletos',
      one: '1 monitor ainda está incompleto',
    );
    return '$_temp0 — uma inspeção agora pode não passar.';
  }

  @override
  String get dtcReadinessSaysNothing =>
      'Este controlador não reportou nenhum monitor de prontidão — pode não ser responsável pelo monitoramento de emissões, e isso não significa que está pronto.';

  @override
  String get dtcReadinessTitle => 'Prontidão de emissões';

  @override
  String get dtcRescanFirst => 'Escaneie de novo primeiro';

  @override
  String get dtcRetry => 'Tentar de novo';

  @override
  String get dtcScanBody =>
      'Lê códigos de falha armazenados Mode 03, pendentes Mode 07 e permanentes Mode 0A.';

  @override
  String get dtcScanTitle => 'Escanear o veículo em busca de códigos de falha';

  @override
  String get dtcScanning => 'Escaneando…';

  @override
  String dtcSelfReportedCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'O próprio controlador reporta $count códigos de falha confirmados.',
      one: 'O próprio controlador reporta 1 código de falha confirmado.',
    );
    return '$_temp0';
  }

  @override
  String get dtcSelfReportedNoCodes =>
      'Segundo este controlador, não há códigos de falha confirmados.';

  @override
  String get dtcSilentCategoryHeadline => 'Esta categoria não respondeu';

  @override
  String get dtcSilentPendingDetail =>
      'Códigos de falha pendentes (Mode 07) não responderam. Esta ECU pode não implementar o serviço, ou a leitura simplesmente pode não ter sido obtida desta vez — a ausência de resposta não permite distinguir as duas possibilidades e não deve ser interpretada como ausência de falhas pendentes. O resultado dos códigos de falha armazenados não é afetado.';

  @override
  String get dtcSilentPermanentDetail =>
      'Códigos de falha permanentes (Mode 0A) não responderam. Esta categoria chegou com a geração OBD-II por volta de 2010, então veículos mais antigos nem sempre a suportam — mas a ausência de resposta também pode significar que a leitura simplesmente não foi obtida desta vez, e não é possível distinguir as duas possibilidades. O resultado dos códigos de falha armazenados não é afetado.';

  @override
  String get dtcStartScan => 'Iniciar varredura';

  @override
  String dtcStoredSilentDetail(Object mode) {
    return 'O veículo não respondeu à consulta Mode $mode, então não se pode confirmar se ele tem códigos de falha armazenados. Isso não é a mesma coisa que não ter códigos de falha.';
  }

  @override
  String dtcTotalCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count códigos',
      one: '1 código',
    );
    return '$_temp0';
  }

  @override
  String get dtcUnconfirmed => 'Não é possível confirmar';

  @override
  String get dtcUnknownError => 'Erro desconhecido';

  @override
  String get dtcUnknownMonitor => 'Monitor desconhecido';

  @override
  String get dtcVerdictCompleteClean =>
      'Nenhum código de falha dos controladores que responderam';

  @override
  String get dtcVerdictPartialClean => 'Parcialmente não confirmado';

  @override
  String get fieldEventBody =>
      'Toque somente com o veículo completamente parado. A ação deve ser feita por um passageiro ou por um operador com o veículo estacionado. Os eventos compartilham uma linha do tempo com os dados OBD brutos, e o app tenta salvá-los imediatamente.';

  @override
  String get fieldEventEngineStarted => 'Motor ligado';

  @override
  String get fieldEventHeading => 'Marcadores de evento de campo';

  @override
  String get fieldEventIgnitionOn => 'Ignição ligada';

  @override
  String get fieldEventMemoryOnly =>
      'Registrado nesta sessão, mas a gravação automática falhou — exporte a transcrição agora.';

  @override
  String fieldEventRecorded(String marker) {
    return 'Registrado e salvo: $marker';
  }

  @override
  String get fieldEventRoadTestStarted => 'Teste de estrada iniciado';

  @override
  String get fieldEventThrottleBlip => 'Toque no acelerador';

  @override
  String get fieldEventUnavailable =>
      'Não há conexão ao vivo com o veículo para registrar.';

  @override
  String get gaugeNoData => 'Sem dados';

  @override
  String gaugeNoDataBecause(String reason) {
    return 'Sem dados — $reason';
  }

  @override
  String gaugeReadingStale(String reading) {
    return '$reading (dados desatualizados)';
  }

  @override
  String get gaugeUnsupportedByVehicle => 'Não suportado por este veículo';

  @override
  String get handshakeNoteAborted =>
      'Interrompido depois que um passo anterior falhou.';

  @override
  String get handshakeNoteEcuRefusedSupportQuery =>
      'A ECU recusou a consulta de suporte (resposta negativa).';

  @override
  String get handshakeNoteEcuSilent => 'A ECU não respondeu.';

  @override
  String get handshakeNoteNotAcknowledged =>
      'O adaptador não enviou uma confirmação para este comando.';

  @override
  String get handshakeNoteNotModeOnePositiveReply =>
      'A resposta não é uma resposta positiva Mode 01.';

  @override
  String get handshakeNotePidEchoMismatch =>
      'A resposta ecoa um PID diferente do que foi pedido.';

  @override
  String get handshakeNoteSupportMaskTooShort =>
      'A resposta de suporte é curta demais; são necessários 41 00 e mais quatro bytes.';

  @override
  String get handshakeNoteTimedOut => 'Tempo esgotado.';

  @override
  String get handshakeStepAdapterVersion => 'Ler a versão do adaptador';

  @override
  String get handshakeStepAdaptiveTiming =>
      'Ativar temporização adaptativa, o ajuste que a folha de dados recomenda';

  @override
  String get handshakeStepBatteryVoltage => 'Ler a tensão da bateria';

  @override
  String get handshakeStepDeviceIdentity =>
      'Ler a string de identificação do dispositivo';

  @override
  String get handshakeStepEchoOff => 'Desligar o eco de comandos';

  @override
  String get handshakeStepLinefeedsOff => 'Desligar quebras de linha';

  @override
  String get handshakeStepMemoryOff => 'Desligar gravações na memória';

  @override
  String get handshakeStepNoReason => 'sem resposta';

  @override
  String get handshakeStepProtocolAuto =>
      'Detectar o protocolo do barramento automaticamente';

  @override
  String get handshakeStepProtocolDescription => 'Ler a descrição do protocolo';

  @override
  String get handshakeStepProtocolNumber => 'Ler o número do protocolo';

  @override
  String get handshakeStepReset => 'Reiniciar o adaptador por software';

  @override
  String get handshakeStepResponseTimeout =>
      'Definir o tempo limite de resposta em cerca de 408 ms';

  @override
  String get handshakeStepSpacesOff =>
      'Desligar espaços, cortando um terço do tráfego';

  @override
  String get handshakeStepSupportProbe =>
      'Perguntar a quais PIDs a ECU oferece suporte, comprovando que um veículo respondeu';

  @override
  String get languageSaveFailed =>
      'Não foi possível salvar o idioma. Tente de novo.';

  @override
  String get languageSectionTitle => 'Language / 語言';

  @override
  String get navDashboard => 'Painel';

  @override
  String get navDtc => 'Códigos de falha';

  @override
  String get navPerformance => 'Tempo';

  @override
  String get navPid => 'PID';

  @override
  String get navSettings => 'Configurações';

  @override
  String get performanceArm => 'Armar o cronômetro';

  @override
  String get performanceDisclaimer =>
      'Os tempos vêm do sinal OBD de velocidade do veículo. A maioria dos veículos marca 1–3 km/h a mais no próprio velocímetro, e o sinal atualiza só cerca de 10–20 vezes por segundo, então um resultado aqui é apenas indicativo — não equivalente a equipamento de teste profissional.';

  @override
  String get performanceHeadline => 'Teste de aceleração';

  @override
  String get performanceNoSpeedSignal =>
      'Não há sinal válido de velocidade do veículo agora (PID 010D). O teste de aceleração não consegue cronometrar uma corrida sem ele.';

  @override
  String get performanceNotConnectedBody =>
      'O teste de aceleração precisa da velocidade do veículo ao vivo. Conecte um adaptador ou inicie o simulador embutido.';

  @override
  String get performanceNotConnectedTitle => 'Não conectado';

  @override
  String get performancePeakSpeed => 'Velocidade máxima';

  @override
  String get performanceReset => 'Reiniciar';

  @override
  String get performanceSecondsUnit => 'segundos';

  @override
  String get performanceSpeedGaugeLabel => 'Velocidade';

  @override
  String get performanceSpeedTraceHeading => 'Traçado de velocidade';

  @override
  String get performanceSplitsHeading => 'Parciais';

  @override
  String get performanceStateAborted =>
      'Esta corrida não foi concluída; abaixo está o que foi registrado antes de parar';

  @override
  String get performanceStateAwaitingSpeedSignal =>
      'Aguardando um sinal de velocidade';

  @override
  String performanceStateAwaitingStandstill(String speed) {
    return 'Pare completamente primeiro — agora $speed km/h';
  }

  @override
  String performanceStateFinished(int target) {
    return 'Concluído 0 → $target km/h';
  }

  @override
  String get performanceStateIdle => 'Escolha uma velocidade-alvo e comece';

  @override
  String get performanceStateRunning => 'Cronometrando';

  @override
  String get performanceStateStaged =>
      'Pronto — o cronômetro começa quando você sair';

  @override
  String get performanceSubhead =>
      'Uma corrida cronometrada partindo da imobilidade até uma velocidade-alvo';

  @override
  String get performanceTargetSpeedHeading => 'Velocidade-alvo';

  @override
  String get pidActionCancel => 'Cancelar';

  @override
  String get pidActionDelete => 'Excluir';

  @override
  String get pidArrangeBody =>
      'Arraste para reordenar. O painel preenche da esquerda para a direita e de cima para baixo, então o que estiver primeiro é visto primeiro.';

  @override
  String get pidArrangeEmptyMessage =>
      'Ative alguns na lista primeiro, depois volte para ordená-los.';

  @override
  String get pidArrangeEmptyTitle => 'Nenhum PID está ativado ainda';

  @override
  String pidBulkActionAddConfirmed(int count) {
    return 'Adicionar os $count confirmados';
  }

  @override
  String get pidBulkActionAllActive => 'Todos já ativados';

  @override
  String get pidBulkActionIncomplete =>
      'Os dados da varredura estão incompletos';

  @override
  String get pidBulkActionLocked => 'Não é possível alterar durante a gravação';

  @override
  String get pidBulkActionPending => 'Aguardando resultados da varredura';

  @override
  String get pidBulkActionZero => 'Sem PIDs com suporte confirmado';

  @override
  String pidBulkAddCount(int count) {
    return 'Adicionar $count';
  }

  @override
  String pidBulkAddDialogTitle(int count) {
    return 'Adicionar $count PIDs com suporte confirmado?';
  }

  @override
  String pidBulkAdded(int count) {
    return 'Adicionados $count PIDs com suporte confirmado.';
  }

  @override
  String pidBulkUnconfirmedBlocks(int count) {
    return '$count blocos de suporte ainda não estão confirmados — isto adiciona só os itens com evidência positiva.';
  }

  @override
  String pidBulkWillAdd(int count) {
    return 'Vai adicionar $count. Quanto mais PIDs estiverem ativados, com menos frequência cada um pode atualizar.';
  }

  @override
  String pidCapabilityConfirmedCount(int confirmed) {
    return '$confirmed confirmados';
  }

  @override
  String get pidCapabilityCoverageNone =>
      'Nenhuma cobertura contígua estabelecida ainda';

  @override
  String pidCapabilityCoverageThroughEnd(String through) {
    return 'Cobertura contígua 01–$through (chegou ao fim)';
  }

  @override
  String pidCapabilityCoverageThroughUnknown(String through) {
    return 'Cobertura contígua 01–$through (desconhecido além disso)';
  }

  @override
  String get pidCapabilityPhaseAttemptFinished =>
      'Esta varredura de suporte terminou';

  @override
  String get pidCapabilityPhaseInterrupted =>
      'A varredura de suporte foi interrompida';

  @override
  String get pidCapabilityPhaseNotStarted => 'Varredura não iniciada';

  @override
  String get pidCapabilityPhaseRunning =>
      'Confirmando a quais PIDs este veículo oferece suporte';

  @override
  String pidCapabilitySemantics(String phase, int confirmed, int unknown) {
    return 'PIDs com suporte do veículo. $phase. $confirmed confirmados. $unknown blocos desconhecidos.';
  }

  @override
  String get pidCapabilityTitle => 'PIDs com suporte do veículo';

  @override
  String pidCapabilityUnknownBlocks(int unknown) {
    return '$unknown blocos desconhecidos';
  }

  @override
  String pidEditorCollision(String name) {
    return 'Um PID personalizado já usa esta combinação ($name). Use outro mode + PID, cabeçalho ou sufixo de nome.';
  }

  @override
  String pidEditorDeleteBody(String name) {
    return 'A definição de “$name” é removida, o medidor some do painel, e isso não pode ser desfeito.';
  }

  @override
  String get pidEditorDeleteTitle => 'Excluir este PID?';

  @override
  String get pidEditorDiscard => 'Descartar';

  @override
  String get pidEditorDiscardBody =>
      'As alterações neste PID não foram salvas e serão perdidas se você sair.';

  @override
  String get pidEditorDiscardTitle => 'Descartar alterações não salvas?';

  @override
  String pidEditorEquationHelper(String valSyntax) {
    return 'A..N mapeiam para os bytes da resposta; SIGNED(), ABS(), LOG10(), $valSyntax e BARO estão disponíveis';
  }

  @override
  String get pidEditorFieldEquation => 'Expressão';

  @override
  String get pidEditorFieldHeader => 'Cabeçalho CAN';

  @override
  String get pidEditorFieldMax => 'Máximo';

  @override
  String get pidEditorFieldMin => 'Mínimo';

  @override
  String get pidEditorFieldModeAndPid => 'Mode + PID';

  @override
  String get pidEditorFieldName => 'Nome';

  @override
  String get pidEditorFieldSample => 'Bytes de resposta de teste';

  @override
  String get pidEditorFieldShortName => 'Nome curto (mostrado no medidor)';

  @override
  String get pidEditorFieldUnits => 'Unidades';

  @override
  String get pidEditorHeaderHelper => '7E0 = motor';

  @override
  String get pidEditorKeepEditing => 'Continuar editando';

  @override
  String get pidEditorModeAndPidHelper => 'Por exemplo 010C ou 221101';

  @override
  String get pidEditorSampleHelper =>
      'Digite hex para pré-visualizar o resultado enquanto digita';

  @override
  String get pidEditorSave => 'Salvar';

  @override
  String get pidEditorSectionFormula => 'Fórmula';

  @override
  String get pidEditorSectionIdentity => 'Identidade';

  @override
  String get pidEditorSectionQuery => 'Consulta';

  @override
  String get pidEditorSectionRangeAndPriority =>
      'Faixa do medidor e prioridade';

  @override
  String get pidEditorTitleEdit => 'Editar PID';

  @override
  String get pidEditorTitleNew => 'Novo PID personalizado';

  @override
  String pidExportFailed(String error) {
    return 'Falha na exportação: $error';
  }

  @override
  String get pidExportNoCustomPids =>
      'Não há PIDs personalizados para exportar.';

  @override
  String get pidImportNothingToImport => 'Nenhuma definição para importar.';

  @override
  String pidImportLandedClean(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importados $count PIDs personalizados.',
      one: 'Importado 1 PID personalizado.',
    );
    return '$_temp0';
  }

  @override
  String pidImportLandedWithNotes(int count, String notes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importados $count itens, $notes.',
      one: 'Importado 1 item, $notes.',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteSkippedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linhas tiveram problemas e foram ignoradas',
      one: '1 linha teve problemas e foi ignorada',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteDefaultedRanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linhas usaram a faixa padrão do medidor',
      one: '1 linha usou a faixa padrão do medidor',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens substituíram definições existentes',
      one: '1 item substituiu uma definição existente',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteDuplicatesInFile(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count linhas duplicavam outra linha no arquivo e foram ignoradas',
      one: '1 linha duplicava outra linha no arquivo e foi ignorada',
    );
    return '$_temp0';
  }

  @override
  String get pidImportPickerFailed =>
      'Não foi possível abrir o seletor de arquivos.';

  @override
  String get pidImportReadFailed => 'Não foi possível ler o arquivo.';

  @override
  String get pidListSeparator => ', ';

  @override
  String get pidManagerActiveOnly => 'Só ativos';

  @override
  String get pidManagerAdd => 'Novo';

  @override
  String get pidManagerArrangeDashboard => 'Organizar painel';

  @override
  String pidManagerCounts(int active, int total) {
    return '$active ativos · $total disponíveis';
  }

  @override
  String get pidManagerExportCsv => 'Exportar PIDs personalizados';

  @override
  String get pidManagerExportTorqueCsv => 'Exportar CSV compatível com Torque';

  @override
  String get pidManagerExportHumanReport =>
      'Exportar relatório de PIDs para leitura';

  @override
  String get pidManagerHeadline => 'Gerenciador de PIDs';

  @override
  String get pidManagerImportCsv => 'Importar CSV';

  @override
  String get pidManagerMoreActions => 'Mais';

  @override
  String get pidManagerNoMatchMessage =>
      'Tente outra palavra-chave ou crie um PID personalizado.';

  @override
  String get pidManagerNoMatchTitle => 'Nenhum PID correspondente';

  @override
  String get pidManagerPowertrainBatteryCatalog =>
      'Catálogo de bateria do trem de força';

  @override
  String get pidManagerSearchHint => 'Buscar por nome ou código PID…';

  @override
  String get pidPickCsvDialogTitle => 'Escolher um CSV de definição de PID';

  @override
  String get pidPillCustom => 'Personalizado';

  @override
  String get pidPillUnsupported => 'Não suportado';

  @override
  String get pidPreviewCannotEvaluate => 'Não é possível avaliar';

  @override
  String get pidPreviewResultLabel => 'Resultado';

  @override
  String pidPreviewSubstituted(double value, String dependencies) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return 'A prévia usa $valueString no lugar de $dependencies; o valor real vem desse PID após a conexão.';
  }

  @override
  String get pidPreviewTitle => 'Prévia ao vivo';

  @override
  String get pidPriorityHigh => 'Alta';

  @override
  String get pidPriorityLow => 'Baixa';

  @override
  String get pidPriorityMedium => 'Média';

  @override
  String get pidPriorityVeryLow => 'Muito baixa';

  @override
  String get pidRowEdit => 'Editar';

  @override
  String pidRowShowOnDashboard(String name) {
    return 'Mostrar $name no painel';
  }

  @override
  String pidRowStaleUnits(String units) {
    return '$units · desatualizado';
  }

  @override
  String powertrainAuthorizationGranted(String profile) {
    return 'Sinais de bateria de $profile estão ativos nesta conexão';
  }

  @override
  String powertrainAuthorizationRefused(String reason) {
    return 'Não foi possível ativar: $reason';
  }

  @override
  String get powertrainCancel => 'Cancelar';

  @override
  String powertrainCatalogCounts(int profiles, int probeable) {
    return 'Perfis: $profiles · Leituras únicas: $probeable';
  }

  @override
  String get powertrainCatalogLoadFailedBody =>
      'A verificação de integridade não passou, então nenhum dado de veículo é exibido ou instalado.';

  @override
  String get powertrainCatalogLoadFailedTitle =>
      'O catálogo offline não pôde ser carregado';

  @override
  String get powertrainCatalogNotVerified =>
      'O catálogo não passou na verificação, por isso nada pode ser instalado.';

  @override
  String get powertrainCatalogRevalidate => 'Verificar de novo';

  @override
  String get powertrainCatalogScopeNote =>
      'O catálogo é amplo, mas “encontramos dados” não é “seu carro é suportado”. Entradas somente para pesquisa nunca carregam um comando. Entradas experimentais Mode 22 podem ser instaladas e varridas, mas cada valor é rotulado como não verificado; Mode 21 experimental é lido uma vez por confirmação.';

  @override
  String get powertrainCatalogSearchHint =>
      'Buscar marca, modelo, variante ou mercado…';

  @override
  String get powertrainCatalogTitle => 'Catálogo de bateria do trem de força';

  @override
  String get powertrainChooseCommandNote =>
      'Um comando por tentativa: sem varredura, sem lote, sem nova tentativa automática.';

  @override
  String get powertrainChooseCommandTitle =>
      'Escolher uma consulta somente leitura fixa';

  @override
  String get powertrainClose => 'Fechar';

  @override
  String get powertrainConfirmAccept => 'Este é o carro';

  @override
  String get powertrainConfirmBody =>
      'Os sinais do perfil instalado só são lidos depois que você confirma que este carro é daquele modelo, e a confirmação vale só para esta conexão.';

  @override
  String get powertrainConfirmButton => 'Confirmar veículo';

  @override
  String get powertrainConfirmDialogBody =>
      'Depois de confirmado, as consultas somente leitura de bateria deste perfil são varridas pelo resto desta conexão. O perfil errado pode produzir números que parecem plausíveis e estão errados — cancele se não tiver certeza.';

  @override
  String get powertrainConfirmDialogTitle => 'Confirmar o veículo conectado';

  @override
  String get powertrainConfirmTitle =>
      'Sinais da bateria do veículo aguardam confirmação';

  @override
  String get powertrainConnectFirst =>
      'Conecte primeiro; a autorização experimental nunca é mantida entre conexões.';

  @override
  String get powertrainConnectionChanged =>
      'A conexão mudou — confirme o veículo de novo para a nova conexão.';

  @override
  String get powertrainEnableLabInSettings =>
      'Ative primeiro o laboratório experimental de bateria em Configurações.';

  @override
  String get powertrainEvidencePhysicalVehicle => 'Veículo do projeto';

  @override
  String get powertrainEvidenceSourceBacked => 'Dados de origem';

  @override
  String get powertrainEvidenceSyntheticRig => 'Bancada sintética';

  @override
  String get powertrainExperimentalDataDisclosure =>
      'Esta é uma leitura candidata rotulada pelos autores da fonte, não uma garantia do fabricante nem de segurança entre modelos; o ELM327 apenas encaminha o comando. O comando bruto e a resposta ficam na transcrição diagnóstica local e não são enviados automaticamente por este recurso; valores decodificados nunca são instalados como PID nem adicionados a um medidor. Cancelar não afeta as funções OBD comuns.';

  @override
  String get powertrainExperimentalDialogTitle =>
      'Confirmar consulta experimental única e somente leitura';

  @override
  String get powertrainExperimentalIdentityAck =>
      'Verifiquei o mercado, o modelo e o ano-modelo que a fonte conhece, e aceito os campos não confirmados';

  @override
  String get powertrainExperimentalParkedAck =>
      'O veículo está estacionado com segurança; entendo que isto lê uma vez e o número ainda pode não se aplicar';

  @override
  String powertrainExperimentalWireLine(String responder, int bytes) {
    return 'Aceita RX $responder apenas, comprimento do payload $bytes bytes';
  }

  @override
  String get powertrainFieldListSeparator => ', ';

  @override
  String get powertrainFieldMarket => 'Mercado';

  @override
  String get powertrainFieldModel => 'Modelo';

  @override
  String get powertrainFieldModelYear => 'Ano-modelo';

  @override
  String get powertrainFieldVariant => 'Variante';

  @override
  String get powertrainFilterAll => 'Todos';

  @override
  String get powertrainIdentityEvidenceExact => 'evidência direta';

  @override
  String get powertrainIdentityEvidenceNone => 'nenhum';

  @override
  String get powertrainIdentityEvidenceSourcePartial => 'evidência parcial';

  @override
  String powertrainIdentityEvidenceSummary(String fields, String unconfirmed) {
    return 'Evidência de identidade da fonte: $fields\nCampos não confirmados: $unconfirmed';
  }

  @override
  String get powertrainIdentityEvidenceUnknown => 'desconhecido';

  @override
  String get powertrainInstallButton => 'Instalar sinais de bateria';

  @override
  String get powertrainInstallConfirm => 'Instalar';

  @override
  String get powertrainInstallDialogTitle =>
      'Instalar os sinais de bateria deste modelo';

  @override
  String get powertrainInstallDisclosureCommunity =>
      'Instalar só adiciona PIDs de bateria somente leitura ao gerenciamento de PIDs. Antes de qualquer leitura começar, cada conexão pede que você confirme no painel que este carro é daquele modelo. Os dados vêm de fontes da comunidade e foram corroborados de forma independente; ainda assim não são uma garantia do fabricante.';

  @override
  String get powertrainInstallDisclosureExperimental =>
      'Instalar só adiciona PIDs de bateria somente leitura ao gerenciamento de PIDs. Antes de qualquer leitura começar, cada conexão pede que você confirme no painel que este carro é daquele modelo. Esta é uma decodificação experimental sem exigência de corroboração independente, não verificada neste veículo, e ainda assim não é uma garantia do fabricante.';

  @override
  String get powertrainInstallDisclosureReady =>
      'Instalar só adiciona PIDs de bateria somente leitura ao gerenciamento de PIDs. Antes de qualquer leitura começar, cada conexão pede que você confirme no painel que este carro é daquele modelo. Os dados de origem são mais completos; ainda assim não são uma garantia do fabricante.';

  @override
  String get powertrainInstallDisclosureResearchOnly =>
      'Instalar só adiciona PIDs de bateria somente leitura ao gerenciamento de PIDs. Antes de qualquer leitura começar, cada conexão pede que você confirme no painel que este carro é daquele modelo. Esta entrada é só para pesquisa e não deve ser instalada.';

  @override
  String get powertrainInstallCatalogShaMissing =>
      'Não é possível instalar: este snapshot do catálogo não tem SHA-256 verificado, por isso não é possível confiar em nenhum dado dele.';

  @override
  String get powertrainInstallPersistFailed =>
      'Não é possível instalar: a lista de perfis instalados não pôde ser salva. Tente de novo; nada foi adicionado ao gerenciamento de PIDs.';

  @override
  String get powertrainInstallProfileNotInCatalog =>
      'Não é possível instalar: esse perfil não está no catálogo verificado.';

  @override
  String get powertrainInstallProfileNotInstallable =>
      'Não é possível instalar: este perfil não está em um estado que permita convertê-lo em PIDs ativos.';

  @override
  String get powertrainInstallYearOutOfRange =>
      'Não é possível instalar: esse ano-modelo está fora da faixa de anos documentada deste perfil.';

  @override
  String get powertrainInstallIdentityAck =>
      'Meu veículo corresponde ao mercado, modelo e ano-modelo acima';

  @override
  String get powertrainInstalledRemoveButton => 'Instalado · remover sinais';

  @override
  String powertrainInstalledSignalsSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Instalados $count sinais. Adicione-os ao painel na página de PIDs; cada conexão precisa de uma confirmação do veículo.',
      one: 'Instalado 1 sinal. Adicione-o ao painel na página de PIDs; cada conexão precisa de uma confirmação do veículo.',
    );
    return '$_temp0';
  }

  @override
  String get powertrainNoMatchBody =>
      'Tente um nome de marca ou modelo, ou mude para outro tipo de trem de força.';

  @override
  String get powertrainNoMatchTitle => 'Nenhum veículo correspondente';

  @override
  String get powertrainNotInstallableInThisRelease =>
      'Não instalável nesta versão';

  @override
  String powertrainPrimarySource(String name, String license) {
    return 'Fonte principal: $name ($license)';
  }

  @override
  String get powertrainProbeChecksPassed =>
      'Passou nas verificações do emissor da resposta, do eco, do comprimento exato, da fórmula e da faixa.';

  @override
  String get powertrainProbeConnectForOneShot =>
      'Conecte para uma consulta única somente leitura';

  @override
  String get powertrainProbeConnectToTryOnce =>
      'Conecte para tentar uma leitura primeiro';

  @override
  String get powertrainProbeDidNotFinish =>
      'A consulta única não terminou; nenhum valor foi publicado ou mantido.';

  @override
  String get powertrainProbeEnableLabFirst =>
      'Ative primeiro o laboratório em Configurações';

  @override
  String get powertrainProbeInProgress => 'Lendo uma vez…';

  @override
  String get powertrainProbeNoValuePublished =>
      'Nenhum valor foi publicado; um erro estrutural ou de decodificação fica em quarentena até você reconectar.';

  @override
  String get powertrainProbeOnceButton => 'Ler só uma vez';

  @override
  String get powertrainProbePassedTitle => 'Consulta única aprovada';

  @override
  String get powertrainProbePickOneRead => 'Escolha um comando, leia uma vez';

  @override
  String get powertrainProbeReconnectFirst => 'Reconecte e tente de novo';

  @override
  String get powertrainProbeRefusedTitle => 'Consulta única recusada';

  @override
  String get powertrainProbeTryOnceFirst => 'Tente uma leitura primeiro';

  @override
  String get powertrainProfileNotVerified =>
      'O perfil não está no catálogo verificado';

  @override
  String get powertrainQuarantinedPill => 'Em quarentena · reconectar';

  @override
  String get powertrainRefusedCatalogHashInvalid =>
      'Não autorizado: o hash de integridade do catálogo não é válido, por isso nada nele pode ser lido.';

  @override
  String get powertrainRefusedCommandNotInProfile =>
      'Não autorizado: esse comando não é um dos comandos próprios deste perfil verificado.';

  @override
  String get powertrainRefusedLabClosed =>
      'O laboratório experimental de bateria foi desligado antes que esta leitura pudesse ser autorizada.';

  @override
  String get powertrainRefusedProfileFailedValidation =>
      'Não autorizado: este perfil não passou na validação do catálogo com o ano-modelo que você escolheu.';

  @override
  String get powertrainRefusedProfileNotInCatalog =>
      'Não autorizado: este perfil não está no catálogo verificado.';

  @override
  String get powertrainRefusedProfileNotProbeable =>
      'Não autorizado: este perfil não permite uma leitura única experimental.';

  @override
  String get powertrainRefusedQuarantinedAfterRejectedRead =>
      'Em quarentena nesta conexão: uma leitura única anterior não passou nas verificações estruturais. Reconecte antes de tentar de novo.';

  @override
  String get powertrainRefusedNotConnectedOrNotInForeground =>
      'A leitura única não foi iniciada: nada está conectado, ou o app não estava em primeiro plano.';

  @override
  String get powertrainRefusedNoLiveAuthorization =>
      'A leitura única não foi iniciada: não há autorização de uso único ativa. Nenhuma foi concedida, ou ela expirou, entrou em cooldown ou foi colocada em quarentena.';

  @override
  String get powertrainRefusedDiscardedAtLifecycleBoundary =>
      'A conexão ou o estado em primeiro plano mudou enquanto a leitura única estava em andamento, por isso a resposta foi descartada em vez de mostrada. Nada falhou, e nada foi mantido.';

  @override
  String powertrainRefusedQuarantinedAtAttemptCap(int attemptCap) {
    return 'Em quarentena nesta conexão: o mesmo comando já foi tentado $attemptCap vezes. Reconecte antes de tentar de novo.';
  }

  @override
  String get powertrainResearchOnlyNeverQueries =>
      'Somente pesquisa — nunca consulta';

  @override
  String get powertrainRestoreStorageErrorRetry =>
      'Ocorreu um erro de armazenamento ao restaurar instalações anteriores. Foi reagendado — tente de novo.';

  @override
  String powertrainSecondarySource(String name, String license) {
    return 'Corroboração independente: $name ($license)';
  }

  @override
  String powertrainSignalCount(int count) {
    return 'Sinais: $count';
  }

  @override
  String powertrainSourceSha256(String hash) {
    return 'Arquivo de origem SHA-256: $hash…';
  }

  @override
  String get powertrainStatusCommunity => 'Comunidade · não verificado';

  @override
  String get powertrainStatusExperimental => 'Experimental · não verificado';

  @override
  String get powertrainStatusExperimentalProbeOnly =>
      'Experimental · ler uma vez';

  @override
  String get powertrainStatusReady => 'Dados de origem mais completos';

  @override
  String get powertrainStatusResearchOnly => 'Somente pesquisa';

  @override
  String powertrainUninstalledSignalsSnack(String name) {
    return 'Removidos os sinais instalados de $name.';
  }

  @override
  String powertrainVehicleYearFixed(int year) {
    return 'Ano-modelo: $year';
  }

  @override
  String get powertrainVehicleYearLabel => 'Ano-modelo';

  @override
  String get recommendedPurchaseDisclosure =>
      'Este é um link de afiliado do mantenedor; uma compra qualificada pode pagar uma comissão ao mantenedor. Não é uma certificação de adaptador nem uma garantia de compra. O conteúdo do anúncio e as revisões do hardware podem mudar, então confira o número completo do modelo e o número NCC antes de comprar. Você também é livre para procurar outros vendedores por conta própria.';

  @override
  String get recommendedPurchaseHeading => 'Adaptador recomendado';

  @override
  String recommendedPurchaseModelLine(String model, String approval) {
    return 'Modelo $model · NCC $approval';
  }

  @override
  String recommendedPurchaseNoAdapterYet(String store) {
    return 'Ainda sem adaptador? Veja o recomendado na $store';
  }

  @override
  String recommendedPurchaseOpenFailed(String store) {
    return 'Não foi possível abrir o link da $store';
  }

  @override
  String get recommendedPurchaseShortDisclosureAction =>
      'Divulgação completa em Configurações';

  @override
  String get recommendedPurchaseShortDisclosureLead =>
      'Este é um link de afiliado, não uma certificação de adaptador.';

  @override
  String get recommendedPurchaseStoreShopee => 'Shopee';

  @override
  String recommendedPurchaseViewOnStore(String store) {
    return 'Ver na $store';
  }

  @override
  String get semanticsFieldSeparator => ', ';

  @override
  String get settingsAdapterConcernsFooter =>
      'Estes são pontos em que o relato do adaptador sobre si mesmo não fecha — não são evidência de que ele leu errado os dados do carro. A única forma de confirmar um valor é uma segunda medição independente (veja o guia de campo).';

  @override
  String get settingsAdapterNoContradictions =>
      'Nenhuma contradição de autodescrição encontrada. Isso só significa que ele é consistente no que diz sobre si mesmo — não é evidência de que o chip é genuíno, e não é evidência de que os números que ele reporta estão corretos. Em um clone, a string de versão é só um texto que alguém escolheu.';

  @override
  String get settingsAdapterNoVersion => '(nenhuma versão reportada)';

  @override
  String get settingsAdapterSelfReportTitle =>
      'O que o adaptador diz sobre si mesmo';

  @override
  String get settingsBatteryLabDialogBody =>
      'Estas são fontes candidatas obtidas por engenharia reversa, não documentação do fabricante, e não suporte do Telltale ao seu veículo. Mesmo uma consulta somente leitura pode acordar um controlador; um número decodificado pode parecer plausível e ainda assim não se aplicar.';

  @override
  String get settingsBatteryLabDialogTitle => 'Ativar o laboratório de bateria';

  @override
  String get settingsBatteryLabDisableNotSaved =>
      'O laboratório de bateria está desligado nesta execução, mas a configuração não pôde ser salva; a próxima abertura pode mostrar o laboratório de novo, e cada consulta ainda precisa da própria confirmação.';

  @override
  String get settingsBatteryLabEnableNotSaved =>
      'Não foi possível salvar a configuração do laboratório de bateria; ele permanece desligado.';

  @override
  String get settingsBatteryLabEvidenceAck =>
      'Entendo que os dados de origem e os testes sintéticos não provam que isso se aplica ao meu próprio veículo';

  @override
  String get settingsBatteryLabSwitchSubtitle =>
      'Só revela consultas únicas somente leitura cujas fontes estão completas e vinculadas a hash. Não instala PIDs, não varre, não adiciona medidores nem trata dados de pesquisa como suporte.';

  @override
  String get settingsBatteryLabSwitchTitle =>
      'Laboratório de bateria (experimental)';

  @override
  String get settingsBatteryLabUnlockReadOnly =>
      'Desbloquear apenas consultas únicas somente leitura';

  @override
  String get settingsBatteryLabWireAck =>
      'Entendo que isto desbloqueia apenas consultas únicas em endereços Mode 21/22 fixos do catálogo — não varredura, não sessão diagnóstica, não acesso de segurança, não escrita, não controle';

  @override
  String get settingsCancel => 'Cancelar';

  @override
  String get settingsCatalogChoose => 'Escolher no catálogo oficial';

  @override
  String get settingsCatalogCorrupt =>
      'O catálogo oficial offline está danificado ou não pôde ser carregado; nada foi aplicado.';

  @override
  String get settingsCatalogNothingApplicable =>
      'Esta configuração oficial não tem nenhum campo que possa ser aplicado com segurança às fórmulas atuais; o perfil existente permanece inalterado.';

  @override
  String get settingsCatalogScope =>
      'Catálogos oficiais: U.S. EPA, Taiwan MOEA, Canada NRCan. Cada snapshot é só daquele mercado, não de todas as marcas ou anos no mundo.';

  @override
  String get settingsCatalogVerifying => 'Verificando o catálogo offline…';

  @override
  String get settingsCatalogChooseMarket =>
      'Escolher o catálogo oficial para consultar';

  @override
  String get settingsCatalogMarketTw => 'Taiwan (MOEA Energy Administration)';

  @override
  String get settingsCatalogMarketUs => 'Estados Unidos (EPA)';

  @override
  String get settingsTwCertificationYear => 'Ano de certificação';

  @override
  String get settingsTwMake => 'Marca de Taiwan';

  @override
  String settingsTwPickerScope(int firstYear, int lastYear) {
    return 'Somente linhas de certificação do mercado de Taiwan para $firstYear–$lastYear. O ano é o ano-calendário de certificação da Energy Administration, não um ano-modelo dos EUA. Uma coincidência nos nomes de marca/modelo não corresponde a uma configuração EPA.';
  }

  @override
  String get settingsTwPickerTitle => 'Catálogo oficial de veículos de Taiwan';

  @override
  String get settingsTwReferenceMassNotCurb =>
      'A massa de referência do veículo não é curb mass e não é aplicada.';

  @override
  String settingsTwWillApplyOnly(String fields) {
    return 'Só $fields serão aplicados. Massa de referência, VE, Cd, área frontal, Crr e eficiência de transmissão permanecem não resolvidos.';
  }

  @override
  String get settingsClose => 'Fechar';

  @override
  String get settingsConnectionSection => 'Conexão';

  @override
  String get settingsDiagnosticsSection => 'Transcrição diagnóstica';

  @override
  String get settingsDisconnect => 'Desconectar';

  @override
  String settingsDrivetrainEfficiency(int percent) {
    return 'Eficiência da transmissão $percent %';
  }

  @override
  String settingsEpaApplyFields(int count) {
    return 'Aplicar $count campos oficiais';
  }

  @override
  String get settingsEpaChooseExact => 'Escolher uma configuração exata';

  @override
  String get settingsEpaCloseNoFields => 'Fechar (nenhum campo a aplicar)';

  @override
  String settingsEpaConfiguration(int epaId) {
    return 'Configuração EPA $epaId';
  }

  @override
  String settingsEpaCylinders(int count) {
    return '$count cil';
  }

  @override
  String get settingsEpaDriveUnknown => 'Tração desconhecida';

  @override
  String get settingsEpaFuelUnknown => 'Combustível desconhecido';

  @override
  String get settingsEpaMake => 'Marca EPA';

  @override
  String get settingsEpaModel => 'Modelo';

  @override
  String get settingsEpaNoConfigurations =>
      'Nenhuma configuração disponível para este modelo';

  @override
  String get settingsEpaNoSafeFields =>
      'Esta configuração não tem nenhum campo que possa ser aplicado com segurança às fórmulas atuais; nada é adivinhado.';

  @override
  String get settingsEpaPickInOrder =>
      'Escolha ano-modelo, marca e modelo nesta ordem';

  @override
  String settingsEpaPickerScope(int firstYear, int lastYear) {
    return 'Somente configurações de snapshot do mercado dos EUA para $firstYear–$lastYear. Modelos que compartilham um nome ainda precisam do ano-modelo, transmissão, combustível e EPA ID para distingui-los.';
  }

  @override
  String get settingsEpaPickerTitle => 'Catálogo oficial de veículos U.S. EPA';

  @override
  String settingsEpaWillApplyOnly(String fields) {
    return 'Só $fields serão aplicados. Massa, VE, Cd, área frontal, Crr e eficiência de transmissão permanecem não resolvidos.';
  }

  @override
  String get settingsEpaYear => 'Ano-modelo';

  @override
  String get settingsExperimentalSection => 'Experimental';

  @override
  String get settingsFieldDisplacement => 'Cilindrada';

  @override
  String get settingsFieldDragCoefficient => 'Coeficiente de arrasto Cd';

  @override
  String get settingsFieldDrivetrain => 'Tração';

  @override
  String get settingsFieldFrontalArea => 'Área frontal';

  @override
  String get settingsFieldFuel => 'Combustível';

  @override
  String get settingsFieldMass => 'Massa';

  @override
  String get settingsFieldMassWithDriver => 'Massa (com motorista)';

  @override
  String get settingsFieldRollingResistance => 'Resistência ao rolamento Crr';

  @override
  String get settingsFieldVolumetricEfficiency => 'Eficiência volumétrica VE';

  @override
  String settingsFuelAfrAndDensity(double afr, int density) {
    return 'Relação ar-combustível $afr · densidade $density g/L';
  }

  @override
  String get settingsFuelAndDrivetrainSection => 'Combustível e tração';

  @override
  String get settingsFuelTypeLabel => 'Tipo de combustível';

  @override
  String get settingsGaugeSkinBody =>
      'Não é só uma mudança de cor — cada um tem face do medidor, ponteiro e movimento diferentes. Todos funcionam em fundos escuros e claros.';

  @override
  String get settingsGaugeSkinTitle => 'Estilo do medidor';

  @override
  String get settingsGoToConnect => 'Ir para Conectar';

  @override
  String get settingsHeadline => 'Configurações';

  @override
  String get settingsLicenseLegalese =>
      'Fontes de bateria do trem de força, transformações e termos de reuso vêm empacotados com este app.';

  @override
  String get settingsListSeparator => ', ';

  @override
  String get settingsManualCommandBody =>
      'Envie um comando direto ao adaptador — por exemplo ATI, ATDPN, 0100. Ele entra na mesma fila da varredura normal e não fura a fila.';

  @override
  String get settingsManualCommandFieldLabel => 'Comando';

  @override
  String get settingsManualCommandNoContent => '(sem conteúdo de resposta)';

  @override
  String get settingsManualCommandSend => 'Enviar';

  @override
  String get settingsManualCommandTitle => 'Comando manual';

  @override
  String get settingsNotConnected => 'Não conectado';

  @override
  String get settingsOpenSourceLicenses =>
      'Licenças de código aberto e de dados';

  @override
  String get settingsProfileConfirmAfterConnect =>
      'Conecte para confirmar este veículo';

  @override
  String get settingsProfileConfirmButton =>
      'Confirmar este veículo nesta conexão';

  @override
  String get settingsProfileConfirmedButton => 'Confirmado nesta conexão';

  @override
  String get settingsProfileConfirmedDetail =>
      'O perfil está confirmado para esta conexão. Alterar qualquer valor, ou reconectar, exige confirmar de novo.';

  @override
  String get settingsProfileEstimatesIntro =>
      'Potência, torque e consumo de combustível são estimados a partir destes parâmetros; quanto mais próximos do veículo real, mais sentido fazem as estimativas.';

  @override
  String get settingsProfileNameProvesNothing =>
      'Um nome de marca ou um VIN sozinho não estabelece massa, arrasto, VE ou eficiência de transmissão.';

  @override
  String get settingsProfileUnconfirmedConnectedDetail =>
      'Não confirmado nesta conexão. Leituras OBD medidas ainda são exibidas, mas valores estimados a partir de massa, VE e arrasto não.';

  @override
  String get settingsProfileUnconfirmedDisconnectedDetail =>
      'Conecte a este veículo antes de confirmar. A confirmação expira a cada reconexão, para que o perfil de um carro nunca seja aplicado ao próximo.';

  @override
  String get settingsProvenanceNoneExact =>
      'Nenhum campo foi resolvido exatamente para este veículo; valores genéricos, digitados à mão e de fontes mais antigas ainda precisam de confirmação.';

  @override
  String settingsProvenanceOnlyExact(String fields) {
    return 'Campos com fonte oficial exata: $fields. Todos os outros campos ainda precisam ser confirmados um a um.';
  }

  @override
  String settingsProvenanceOrigins(
    int official,
    int user,
    int generic,
    int scientific,
    int total,
  ) {
    return 'Proveniência: oficial ou fabricante $official / $total campos · informado pelo usuário $user / $total · padrão genérico $generic / $total · modelo científico $scientific / $total';
  }

  @override
  String settingsProvenancePublishers(String publishers) {
    return 'Fontes: $publishers';
  }

  @override
  String settingsProvenanceResolution(
    int exact,
    int sessionConfirmed,
    int unresolved,
    int ambiguous,
    int conflict,
    int total,
  ) {
    return 'Resolução: oficial exata $exact / $total campos · confirmado nesta sessão $sessionConfirmed / $total · não resolvido $unresolved / $total · ambíguo $ambiguous / $total · conflitante $conflict / $total';
  }

  @override
  String get settingsStandardsFooter =>
      'A implementação OBD2 deste app segue padrões públicos, incluindo SAE J1979 e a folha de dados do ELM327; todas as fórmulas e todos os comandos AT que afetam o comportamento do hardware são verificados de forma cruzada, e os resultados são registrados em docs/protocol-deviations.zh-TW.md. Este app não é afiliado ao Torque ou Torque Pro.';

  @override
  String get settingsThemeDark => 'Escuro';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeSystem => 'Seguir o sistema';

  @override
  String get settingsVehicleProfileSection => 'Perfil do veículo';

  @override
  String get settingsVinConflict => 'Conflito de VIN';

  @override
  String get settingsVinConflictDetail =>
      'Os controladores reportaram VINs diferentes, por isso a identidade do veículo não pode ser confirmada; todos os candidatos foram descartados.';

  @override
  String get settingsVinNotRead => 'VIN ainda não lido';

  @override
  String get settingsVinNotReadConnectedDetail =>
      'O VIN Mode 09 pode ser lido do veículo agora; a identidade é mantida só nesta conexão. A transcrição diagnóstica bruta ainda pode conter o VIN.';

  @override
  String get settingsVinNotReadDisconnectedDetail =>
      'Depois de conectar, o VIN que o veículo reporta sobre si mesmo pode ser lido; a identidade não passa para a próxima conexão. A transcrição diagnóstica bruta ainda pode conter o VIN.';

  @override
  String get settingsVinRead => 'Ler VIN';

  @override
  String get settingsVinReading => 'Lendo…';

  @override
  String get settingsVinReportedDetail =>
      'Um VIN é o que o veículo reporta sobre si mesmo; ele não verifica as especificações do modelo. A identidade não é mantida entre conexões; a transcrição diagnóstica ainda pode conter o VIN.';

  @override
  String get settingsVinSimulatorReported => 'VIN reportado pelo simulador';

  @override
  String get settingsVinUnavailable => 'VIN indisponível';

  @override
  String get settingsVinUnavailableDetail =>
      'O veículo pode não oferecer um, a resposta pode ter ficado incompleta, ou não foi lido nesta conexão; nada é adivinhado e nenhum caractere é preenchido.';

  @override
  String get settingsVinVehicleReported => 'VIN reportado pelo veículo';

  @override
  String get startupCannotComplete =>
      'Não é possível concluir as verificações de inicialização';

  @override
  String get startupChecking =>
      'Verificando cache local de compartilhamento e registros de telemetria';

  @override
  String get startupRestartHint =>
      'Não foi possível confirmar o cache local de compartilhamento ou os registros de telemetria. Feche o Telltale por completo e abra de novo para que o arquivo errado não seja sobrescrito, excluído ou compartilhado.';

  @override
  String get startupRestartRequired =>
      'Reinício necessário para continuar com segurança';

  @override
  String get startupRetry => 'Tentar de novo';

  @override
  String get startupRetryHint =>
      'Mantenha o Telltale em primeiro plano e tente de novo depois que as outras operações de arquivo terminarem. Gravação, reprodução, exportação e exclusão permanecem fechadas até a inicialização ser concluída.';

  @override
  String get telemetryArtifactRestartRequired =>
      'O estado das operações locais de arquivo não pode ser confirmado. Feche o Telltale por completo e abra de novo antes de continuar';

  @override
  String get telemetryBlockedByRecorder => 'Pare e salve a gravação primeiro';

  @override
  String get telemetryCancel => 'Cancelar';

  @override
  String get telemetryDamagedCollision =>
      'Um arquivo concluído e um inacabado compartilham este id — nenhum dos dois foi escolhido';

  @override
  String get telemetryDamagedCorrupt =>
      'A gravação está danificada e não pode ser lida com segurança';

  @override
  String telemetryDamagedFileTime(String time) {
    return 'Hora do arquivo $time';
  }

  @override
  String get telemetryDelete => 'Excluir';

  @override
  String telemetryDeleteDamagedBody(String id, String time) {
    return 'Esta ação exclui $id (hora do arquivo $time) e não pode ser desfeita.';
  }

  @override
  String get telemetryDeleteDamagedTitle => 'Excluir esta gravação danificada?';

  @override
  String get telemetryDeleteDamagedTooltip => 'Excluir gravação danificada';

  @override
  String telemetryDeleteFailed(String reason) {
    return 'A exclusão não terminou: $reason';
  }

  @override
  String get telemetryDeleteNeedsConfirmation =>
      'Confirme esta exclusão primeiro';

  @override
  String telemetryDeleteSessionBody(String time) {
    return 'Esta ação exclui a gravação de $time e não pode ser desfeita.';
  }

  @override
  String get telemetryDeleteSessionTitle => 'Excluir esta gravação local?';

  @override
  String get telemetryDemoData => 'Dados do simulador embutido';

  @override
  String get telemetryDismissNotice => 'Dispensar';

  @override
  String get telemetryEndedByBackground =>
      'Parou quando o Telltale foi para segundo plano';

  @override
  String get telemetryEndedByConfigurationChanged => 'A seleção de PIDs mudou';

  @override
  String get telemetryEndedByDisconnect => 'Parou quando a conexão caiu';

  @override
  String telemetryEndedByDurationLimit(int minutes) {
    return 'Atingiu o limite de $minutes minutos';
  }

  @override
  String get telemetryEndedByLibrarySizeLimit =>
      'O armazenamento local de gravações está cheio';

  @override
  String get telemetryEndedByRecoveredAfterInterruption =>
      'Recuperado após a última interrupção';

  @override
  String get telemetryEndedBySessionReplacement =>
      'A sessão de conexão foi substituída';

  @override
  String get telemetryEndedBySessionSizeLimit =>
      'Esta gravação atingiu o limite de tamanho';

  @override
  String get telemetryEndedByStorageBackpressure =>
      'O armazenamento não conseguiu acompanhar';

  @override
  String get telemetryEndedByStorageFailure => 'Falha ao salvar';

  @override
  String get telemetryEndedByUser => 'Parado por você';

  @override
  String get telemetryExport => 'Exportar';

  @override
  String get telemetryExportCsv => 'Exportar CSV';

  @override
  String telemetryExportFailed(String reason) {
    return 'A exportação não terminou: $reason';
  }

  @override
  String get telemetryExportJson => 'Exportar JSON';

  @override
  String get telemetryExportSheetTitle => 'Exportar uma gravação local';

  @override
  String telemetryGapCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lacunas',
      one: '1 lacuna',
    );
    return '$_temp0';
  }

  @override
  String telemetryHistoryEntrySubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grupos salvos — reproduzir e exportar offline',
      one: '1 grupo salvo — reproduzir e exportar offline',
    );
    return '$_temp0';
  }

  @override
  String telemetryLibraryBytes(String used, int limit) {
    return '$used/$limit MiB';
  }

  @override
  String telemetryLibraryGroupCount(int groups, int limit) {
    return '$groups/$limit grupos';
  }

  @override
  String telemetryLibraryOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grupos a mais não mostrados',
      one: '1 grupo a mais não mostrado',
    );
    return '$_temp0';
  }

  @override
  String telemetryLibraryQuotaSemantics(
    int groups,
    int groupLimit,
    String used,
    int byteLimit,
  ) {
    return 'Armazenamento local: $groups de $groupLimit grupos, $used de $byteLimit MiB';
  }

  @override
  String get telemetryNotConnected => 'Não conectado';

  @override
  String get telemetryOfflineSampledReplay => 'Reprodução amostrada offline';

  @override
  String get telemetryOpenHistory => 'Abrir gravações locais';

  @override
  String get telemetryPause => 'Pausar';

  @override
  String get telemetryPendingOwnerRecovery =>
      'Este processo ainda mantém a operação. Se ficar assim, feche o Telltale por completo e abra de novo';

  @override
  String telemetryPhraseJoin(String first, String second) {
    return '$first. $second';
  }

  @override
  String get telemetryPlay => 'Reproduzir';

  @override
  String telemetryRecorderDisclosure(int laneLimit, int activeCount) {
    return 'Grava apenas os sinais OBD que você ativou — sem localização, VIN ou dados de conta. As tendências mostram no máximo $laneLimit sinais; uma gravação guarda todos os $activeCount sinais ativos e adiciona potência estimada e vazão de combustível estimada, que se apoiam nas premissas do veículo.';
  }

  @override
  String get telemetryRecorderPhaseAwaitingValues =>
      'Gravando — ainda sem valores';

  @override
  String get telemetryRecorderPhaseCompleted => 'Gravação salva';

  @override
  String get telemetryRecorderPhaseFailed => 'Falha ao salvar a gravação';

  @override
  String get telemetryRecorderPhaseFinalizing => 'Salvando a gravação';

  @override
  String get telemetryRecorderPhaseIdle => 'Gravação local em primeiro plano';

  @override
  String get telemetryRecorderPhasePreparing => 'Preparando para gravar';

  @override
  String get telemetryRecorderPhaseRecording => 'Gravando';

  @override
  String telemetryRecorderStripRecording(String duration) {
    return 'Gravando $duration';
  }

  @override
  String telemetryRecoveryCleaned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos inacabados sem valores válidos foram limpos',
      one: '1 arquivo inacabado sem valores válidos foi limpo',
    );
    return '$_temp0';
  }

  @override
  String telemetryRecoveryDamaged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count arquivos danificados ou conflitantes foram deixados inalterados',
      one: '1 arquivo danificado ou conflitante foi deixado inalterado',
    );
    return '$_temp0';
  }

  @override
  String get telemetryRecoveryDamagedNote =>
      'Conteúdo danificado nunca é usado para reprodução ou exportação, e só pode ser excluído manualmente quando for seguro fazê-lo.';

  @override
  String telemetryRecoveryInstalled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gravações interrompidas foram seladas com segurança',
      one: '1 gravação interrompida foi selada com segurança',
    );
    return '$_temp0';
  }

  @override
  String get telemetryRecoveryTitle =>
      'Verificação de inicialização das gravações concluída';

  @override
  String get telemetryReload => 'Recarregar';

  @override
  String telemetryReplayBreakCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count interrupções',
      one: '1 interrupção',
    );
    return '$_temp0';
  }

  @override
  String get telemetryReplayLoadFailed =>
      'Não foi possível carregar a gravação';

  @override
  String telemetryReplayPositionSemantics(int percent) {
    return 'Posição da reprodução $percent%';
  }

  @override
  String telemetryReplaySampleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pontos amostrados',
      one: '1 ponto amostrado',
    );
    return '$_temp0';
  }

  @override
  String get telemetryReplayTitle => 'Reprodução da gravação';

  @override
  String get telemetryReplayUnreadable =>
      'A gravação está danificada ou não pode ser lida';

  @override
  String get telemetryRestartToRepairSave =>
      'O salvamento não terminou — reinicie o Telltale para reparar as gravações';

  @override
  String get telemetryRestartToRepairStartup =>
      'A limpeza de inicialização não terminou — reinicie o Telltale para reparar as gravações';

  @override
  String get telemetryReturnToTrends => 'Voltar às tendências';

  @override
  String get telemetryRigData => 'Dados da bancada de teste';

  @override
  String telemetrySentenceJoin(String first, String second) {
    return '$first. $second';
  }

  @override
  String get telemetrySessionsDamaged => 'Arquivos de gravação danificados';

  @override
  String get telemetrySessionsEmpty =>
      'Ainda sem gravações locais\nConecte e depois comece a gravar';

  @override
  String get telemetrySessionsLoadFailed =>
      'Não foi possível carregar — tentar de novo';

  @override
  String get telemetrySessionsReplayable =>
      'Gravações que você pode reproduzir';

  @override
  String get telemetrySessionsTitle => 'Gravações locais';

  @override
  String telemetrySignalCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sinais',
      one: '1 sinal',
    );
    return '$_temp0';
  }

  @override
  String get telemetryStartBusy =>
      'Outra gravação ou operação de arquivo ainda não terminou';

  @override
  String get telemetryStartCannotCreateFile =>
      'Não foi possível criar o arquivo de gravação';

  @override
  String get telemetryStartInvalidConfiguration =>
      'Esta seleção de PID não pode ser gravada com segurança — verifique as definições';

  @override
  String get telemetryStartInvalidatedBackground =>
      'O Telltale foi para segundo plano — nenhuma gravação começou';

  @override
  String get telemetryStartInvalidatedDisconnect =>
      'A conexão caiu — nenhuma gravação começou';

  @override
  String get telemetryStartInvalidatedSessionReplacement =>
      'A sessão de conexão foi substituída — nenhuma gravação começou';

  @override
  String get telemetryStartLibraryByteLimit =>
      'Armazenamento local insuficiente para uma gravação — exporte ou exclua algumas primeiro';

  @override
  String telemetryStartLibraryGroupLimit(int limit) {
    return 'As gravações locais atingiram o limite de $limit — exporte ou exclua algumas primeiro';
  }

  @override
  String get telemetryStartMoving => 'Estacione o veículo primeiro';

  @override
  String get telemetryStartNeedsActivePid => 'Ative pelo menos um PID primeiro';

  @override
  String get telemetryStartNeedsConnection =>
      'Conecte antes de iniciar uma gravação';

  @override
  String get telemetryStartNeedsForeground =>
      'Traga o Telltale para o primeiro plano antes de iniciar uma gravação';

  @override
  String get telemetryStartRecording => 'Gravação iniciada';

  @override
  String get telemetryStartRecordingButton => 'Iniciar gravação';

  @override
  String get telemetryStartSpeedUnknown =>
      'Não é possível confirmar que o veículo está parado — desconecte primeiro';

  @override
  String get telemetryStartTooManyPids =>
      'A gravação mantém as colunas de potência estimada e combustível estimado — desative alguns PIDs primeiro';

  @override
  String get telemetryStarting => 'Iniciando';

  @override
  String get telemetryStatusBusError => 'Erro de barramento';

  @override
  String telemetryStatusCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count status',
      one: '1 status',
    );
    return '$_temp0';
  }

  @override
  String get telemetryStatusFormulaError => 'Erro de fórmula';

  @override
  String get telemetryStatusHeaderMismatch =>
      'Cabeçalho não corresponde a este barramento';

  @override
  String get telemetryStatusNoAnswer => 'Sem resposta — tentará de novo';

  @override
  String get telemetryStatusStale => 'Dados desatualizados';

  @override
  String get telemetryStatusUnsafeServiceRefusal =>
      'Não é uma consulta somente leitura — nada foi enviado';

  @override
  String get telemetryStatusUnsupported =>
      'O controlador respondeu que não oferece suporte a isto';

  @override
  String get telemetryStopAndSave => 'Parar e salvar';

  @override
  String telemetryValueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count valores válidos',
      one: '1 valor válido',
    );
    return '$_temp0';
  }

  @override
  String get transcriptDelete => 'Excluir';

  @override
  String get transcriptDeleteBusy =>
      'Outra operação de arquivo ainda não terminou.';

  @override
  String get transcriptDeleteFailed =>
      'Não foi possível excluir a transcrição da conexão anterior.';

  @override
  String get transcriptDeleteRefusedBySafety =>
      'A velocidade ou o estado da conexão atuais não permitem excluir a transcrição.';

  @override
  String get transcriptExport => 'Exportar';

  @override
  String get transcriptExportButton => 'Exportar transcrição';

  @override
  String get transcriptExportExplanation =>
      'Esta conexão guarda o handshake inicial e o tráfego bruto mais recente; se uma conexão longa omitir o meio, o arquivo informa isso. Quando algo não puder ser lido no carro, exportar a transcrição e trazê-la de volta vale muito mais do que uma mensagem na tela.';

  @override
  String transcriptExportFailed(String error) {
    return 'Falha na exportação: $error';
  }

  @override
  String get transcriptExportWithHex => 'Com hex';

  @override
  String get transcriptNothingToExport => 'Não há transcrição para exportar.';

  @override
  String transcriptRecoveredBody(String timestamp, String size) {
    return 'Deixada em $timestamp, $size. Sobreviveu ao encerramento do Telltale pelo sistema ou à perda de energia do celular.';
  }

  @override
  String get transcriptRecoveredChanged =>
      'A transcrição da conexão anterior mudou — verifique de novo.';

  @override
  String get transcriptRecoveredTitle => 'Transcrição da conexão anterior';

  @override
  String transcriptSizeBytes(int bytes) {
    String _temp0 = intl.Intl.pluralLogic(
      bytes,
      locale: localeName,
      other: '$bytes bytes',
      one: '1 byte',
    );
    return '$_temp0';
  }

  @override
  String get trendAxisNow => 'Agora';

  @override
  String get trendChooseSignals => 'Escolher sinais';

  @override
  String get trendLiveData => 'Dados ao vivo';

  @override
  String get trendNoSignalsBody =>
      'Ative primeiro, na página de PID, os sinais que deseja acompanhar.';

  @override
  String get trendNoSignalsTitle => 'Nenhum sinal de tendência disponível';

  @override
  String get trendNoUnits => 'Sem unidades';

  @override
  String trendPickSignalsBody(int limit) {
    return 'Compare até $limit sinais. Isso não altera quais PIDs são varridos.';
  }

  @override
  String get trendPickSignalsTitle => 'Escolher sinais de tendência';

  @override
  String trendRemoveSignal(String name) {
    return 'Remover $name';
  }

  @override
  String get trendSelectionSaveFailed =>
      'Não foi possível salvar a seleção de exibição da tendência';

  @override
  String trendSheetBody(int limit) {
    return 'Escolha no máximo $limit. Isso só muda o gráfico, não a varredura de PID nem uma gravação em andamento.';
  }

  @override
  String trendSheetDone(int selected, int limit) {
    return 'Pronto · $selected/$limit';
  }

  @override
  String get trendSignalNoLongerActive =>
      'Um desses sinais não está mais na lista de observação de PID';

  @override
  String get trendSignalsHeading => 'Sinais de tendência';

  @override
  String trendTooManySelected(int limit) {
    return 'Escolha no máximo $limit';
  }

  @override
  String trendWindowSemantics(int seconds) {
    return 'Mostrando os últimos $seconds segundos';
  }

  @override
  String get wearBack => 'Voltar';

  @override
  String get wearBatteryVoltageLabel => 'Bateria';

  @override
  String get wearBleAdapters => 'Adaptadores BLE';

  @override
  String get wearCancel => 'Cancelar';

  @override
  String get wearConfirmVehicle => 'Confirmar veículo';

  @override
  String get wearConfirmVehicleAccept => 'Sim, este carro';

  @override
  String get wearConfirmVehicleBody =>
      'Depois de confirmado, as consultas somente leitura da bateria deste modelo são varridas pelo restante desta conexão. O modelo errado pode devolver um número que parece plausível, mas está errado — cancele se não tiver certeza.';

  @override
  String wearConnectFailed(String adapter) {
    return 'Não foi possível conectar: $adapter';
  }

  @override
  String get wearConnecting => 'Conectando…';

  @override
  String get wearDemoSimulator => 'Simulador Demo';

  @override
  String get wearDisconnect => 'Desconectar';

  @override
  String get wearDisconnectQuestion => 'Desconectar?';

  @override
  String get wearNoDevicesFound => 'Nenhum dispositivo encontrado';

  @override
  String get wearPermissionBluetooth => 'Bluetooth';

  @override
  String get wearPermissionLocation => 'Localização';

  @override
  String get wearScanAgain => 'Reescanear';

  @override
  String get wearScanFailed => 'Falha no escaneamento — tente de novo';

  @override
  String wearScanPermissionNeeded(String permission) {
    return 'O escaneamento precisa da permissão de $permission';
  }

  @override
  String wearScanPermissionPermanentlyDenied(String permission) {
    return 'A permissão de $permission foi negada permanentemente — ative-a nas configurações do sistema e tente de novo';
  }

  @override
  String get wearScanning => 'Escaneando…';

  @override
  String get telemetryRecorderNotRecording => 'Não está gravando';

  @override
  String get dtcKindStored => 'Armazenado';

  @override
  String get dtcKindPending => 'Pendente';

  @override
  String get dtcKindPermanent => 'Permanente';

  @override
  String get dtcKindStoredExplanation =>
      'Uma falha confirmada; a luz de falha do painel costuma estar acesa.';

  @override
  String get dtcKindPendingExplanation =>
      'Detectada uma vez e ainda não atingiu o limiar de confirmação.';

  @override
  String get dtcKindPermanentExplanation =>
      'Não pode ser limpo com um scanner. A ECU o limpa sozinha, e só depois de ter confirmado o reparo.';

  @override
  String get dtcSystemPowertrain => 'Trem de força';

  @override
  String get dtcSystemChassis => 'Chassi';

  @override
  String get dtcSystemBody => 'Carroceria';

  @override
  String get dtcSystemNetwork => 'Rede';

  @override
  String get dtcSubsystemFuelAirMeteringAndAuxiliaryEmissions =>
      'Dosagem de combustível e ar, e controles auxiliares de emissões';

  @override
  String get dtcSubsystemFuelAirMetering => 'Dosagem de combustível e ar';

  @override
  String get dtcSubsystemFuelAirMeteringInjectorCircuit =>
      'Dosagem de combustível e ar (circuito do injetor)';

  @override
  String get dtcSubsystemIgnitionOrMisfire =>
      'Sistema de ignição ou falha de ignição';

  @override
  String get dtcSubsystemAuxiliaryEmissionControls =>
      'Controles auxiliares de emissões';

  @override
  String get dtcSubsystemSpeedAndIdleControl =>
      'Controle de velocidade do veículo e sistema de marcha lenta';

  @override
  String get dtcSubsystemComputerOutputCircuit =>
      'Circuito de saída do computador';

  @override
  String get dtcSubsystemTransmission => 'Transmissão';

  @override
  String get dtcSubsystemControlModuleSignals =>
      'Módulos de controle, sinais de entrada e saída';

  @override
  String get dtcDescriptionB0001 =>
      'Falha no controle de acionamento do airbag do motorista';

  @override
  String get dtcDescriptionP0011 =>
      'Posição do comando A — avanço excessivo ou desempenho do sistema (Banco 1)';

  @override
  String get dtcDescriptionP0014 =>
      'Posição do comando B — avanço excessivo ou desempenho do sistema (Banco 1)';

  @override
  String get dtcDescriptionP0016 =>
      'Correlação entre posição do virabrequim e posição do comando (Banco 1 Sensor A)';

  @override
  String get dtcDescriptionP0087 =>
      'Pressão da galeria/sistema de combustível muito baixa';

  @override
  String get dtcDescriptionP0088 =>
      'Pressão da galeria/sistema de combustível muito alta';

  @override
  String get dtcDescriptionP0100 =>
      'Mau funcionamento do circuito do sensor de massa de ar (MAF)';

  @override
  String get dtcDescriptionP0101 =>
      'Problema de faixa/desempenho do sensor de massa de ar';

  @override
  String get dtcDescriptionP0102 =>
      'Entrada baixa no circuito do sensor de massa de ar';

  @override
  String get dtcDescriptionP0103 =>
      'Entrada alta no circuito do sensor de massa de ar';

  @override
  String get dtcDescriptionP0105 =>
      'Mau funcionamento do circuito do sensor de pressão absoluta do coletor/pressão barométrica';

  @override
  String get dtcDescriptionP0106 =>
      'Problema de faixa/desempenho do sensor de pressão absoluta do coletor';

  @override
  String get dtcDescriptionP0107 =>
      'Entrada baixa no circuito do sensor de pressão absoluta do coletor';

  @override
  String get dtcDescriptionP0108 =>
      'Entrada alta no circuito do sensor de pressão absoluta do coletor';

  @override
  String get dtcDescriptionP0110 =>
      'Mau funcionamento do circuito do sensor de temperatura do ar de admissão';

  @override
  String get dtcDescriptionP0111 =>
      'Problema de faixa/desempenho do sensor de temperatura do ar de admissão';

  @override
  String get dtcDescriptionP0112 =>
      'Entrada baixa no circuito do sensor de temperatura do ar de admissão';

  @override
  String get dtcDescriptionP0113 =>
      'Entrada alta no circuito do sensor de temperatura do ar de admissão';

  @override
  String get dtcDescriptionP0115 =>
      'Mau funcionamento do circuito do sensor de temperatura do líquido de arrefecimento';

  @override
  String get dtcDescriptionP0116 =>
      'Problema de faixa/desempenho do sensor de temperatura do líquido de arrefecimento';

  @override
  String get dtcDescriptionP0117 =>
      'Entrada baixa no circuito do sensor de temperatura do líquido de arrefecimento';

  @override
  String get dtcDescriptionP0118 =>
      'Entrada alta no circuito do sensor de temperatura do líquido de arrefecimento';

  @override
  String get dtcDescriptionP0120 =>
      'Mau funcionamento do circuito do sensor de posição da borboleta';

  @override
  String get dtcDescriptionP0121 =>
      'Problema de faixa/desempenho do sensor de posição da borboleta';

  @override
  String get dtcDescriptionP0122 =>
      'Entrada baixa no circuito do sensor de posição da borboleta';

  @override
  String get dtcDescriptionP0123 =>
      'Entrada alta no circuito do sensor de posição da borboleta';

  @override
  String get dtcDescriptionP0125 =>
      'Temperatura do líquido de arrefecimento insuficiente para controle de combustível em malha fechada';

  @override
  String get dtcDescriptionP0128 =>
      'Temperatura do líquido de arrefecimento abaixo da temperatura de regulagem do termostato';

  @override
  String get dtcDescriptionP0130 =>
      'Mau funcionamento do circuito do sensor de oxigênio (Banco 1 Sensor 1)';

  @override
  String get dtcDescriptionP0131 =>
      'Tensão baixa no circuito do sensor de oxigênio (Banco 1 Sensor 1)';

  @override
  String get dtcDescriptionP0132 =>
      'Tensão alta no circuito do sensor de oxigênio (Banco 1 Sensor 1)';

  @override
  String get dtcDescriptionP0133 =>
      'Resposta lenta do circuito do sensor de oxigênio (Banco 1 Sensor 1)';

  @override
  String get dtcDescriptionP0134 =>
      'Nenhuma atividade detectada no circuito do sensor de oxigênio (Banco 1 Sensor 1)';

  @override
  String get dtcDescriptionP0135 =>
      'Mau funcionamento do circuito do aquecedor do sensor de oxigênio (Banco 1 Sensor 1)';

  @override
  String get dtcDescriptionP0136 =>
      'Mau funcionamento do circuito do sensor de oxigênio (Banco 1 Sensor 2)';

  @override
  String get dtcDescriptionP0137 =>
      'Tensão baixa no circuito do sensor de oxigênio (Banco 1 Sensor 2)';

  @override
  String get dtcDescriptionP0138 =>
      'Tensão alta no circuito do sensor de oxigênio (Banco 1 Sensor 2)';

  @override
  String get dtcDescriptionP0140 =>
      'Nenhuma atividade detectada no circuito do sensor de oxigênio (Banco 1 Sensor 2)';

  @override
  String get dtcDescriptionP0141 =>
      'Mau funcionamento do circuito do aquecedor do sensor de oxigênio (Banco 1 Sensor 2)';

  @override
  String get dtcDescriptionP0150 =>
      'Mau funcionamento do circuito do sensor de oxigênio (Banco 2 Sensor 1)';

  @override
  String get dtcDescriptionP0155 =>
      'Mau funcionamento do circuito do aquecedor do sensor de oxigênio (Banco 2 Sensor 1)';

  @override
  String get dtcDescriptionP0156 =>
      'Mau funcionamento do circuito do sensor de oxigênio (Banco 2 Sensor 2)';

  @override
  String get dtcDescriptionP0161 =>
      'Mau funcionamento do circuito do aquecedor do sensor de oxigênio (Banco 2 Sensor 2)';

  @override
  String get dtcDescriptionP0170 =>
      'Mau funcionamento do ajuste de combustível (Banco 1)';

  @override
  String get dtcDescriptionP0171 => 'Sistema muito pobre (Banco 1)';

  @override
  String get dtcDescriptionP0172 => 'Sistema muito rico (Banco 1)';

  @override
  String get dtcDescriptionP0173 =>
      'Mau funcionamento do ajuste de combustível (Banco 2)';

  @override
  String get dtcDescriptionP0174 => 'Sistema muito pobre (Banco 2)';

  @override
  String get dtcDescriptionP0175 => 'Sistema muito rico (Banco 2)';

  @override
  String get dtcDescriptionP0190 =>
      'Mau funcionamento do circuito do sensor de pressão da galeria de combustível';

  @override
  String get dtcDescriptionP0201 =>
      'Mau funcionamento ou circuito aberto do injetor — cilindro 1';

  @override
  String get dtcDescriptionP0202 =>
      'Mau funcionamento ou circuito aberto do injetor — cilindro 2';

  @override
  String get dtcDescriptionP0203 =>
      'Mau funcionamento ou circuito aberto do injetor — cilindro 3';

  @override
  String get dtcDescriptionP0204 =>
      'Mau funcionamento ou circuito aberto do injetor — cilindro 4';

  @override
  String get dtcDescriptionP0217 => 'Condição de superaquecimento do motor';

  @override
  String get dtcDescriptionP0221 =>
      'Problema de faixa/desempenho do sensor B de posição da borboleta/pedal';

  @override
  String get dtcDescriptionP0222 =>
      'Entrada baixa no circuito do sensor B de posição da borboleta/pedal';

  @override
  String get dtcDescriptionP0223 =>
      'Entrada alta no circuito do sensor B de posição da borboleta/pedal';

  @override
  String get dtcDescriptionP0234 =>
      'Condição de pressão de sobrealimentação excessiva do turbocompressor/compressor';

  @override
  String get dtcDescriptionP0299 =>
      'Condição de pressão de sobrealimentação insuficiente do turbocompressor/compressor A';

  @override
  String get dtcDescriptionP0300 =>
      'Falha de ignição aleatória ou em vários cilindros detectada';

  @override
  String get dtcDescriptionP0301 => 'Falha de ignição no cilindro 1 detectada';

  @override
  String get dtcDescriptionP0302 => 'Falha de ignição no cilindro 2 detectada';

  @override
  String get dtcDescriptionP0303 => 'Falha de ignição no cilindro 3 detectada';

  @override
  String get dtcDescriptionP0304 => 'Falha de ignição no cilindro 4 detectada';

  @override
  String get dtcDescriptionP0305 => 'Falha de ignição no cilindro 5 detectada';

  @override
  String get dtcDescriptionP0306 => 'Falha de ignição no cilindro 6 detectada';

  @override
  String get dtcDescriptionP0307 => 'Falha de ignição no cilindro 7 detectada';

  @override
  String get dtcDescriptionP0308 => 'Falha de ignição no cilindro 8 detectada';

  @override
  String get dtcDescriptionP0316 =>
      'Falha de ignição detectada imediatamente após a partida';

  @override
  String get dtcDescriptionP0325 =>
      'Mau funcionamento do circuito do sensor de detonação (Banco 1)';

  @override
  String get dtcDescriptionP0326 =>
      'Problema de faixa/desempenho do sensor de detonação (Banco 1)';

  @override
  String get dtcDescriptionP0327 =>
      'Entrada baixa no circuito do sensor de detonação (Banco 1)';

  @override
  String get dtcDescriptionP0328 =>
      'Entrada alta no circuito do sensor de detonação (Banco 1)';

  @override
  String get dtcDescriptionP0330 =>
      'Mau funcionamento do circuito do sensor de detonação (Banco 2)';

  @override
  String get dtcDescriptionP0335 =>
      'Mau funcionamento do circuito do sensor de posição do virabrequim';

  @override
  String get dtcDescriptionP0336 =>
      'Problema de faixa/desempenho do sensor de posição do virabrequim';

  @override
  String get dtcDescriptionP0340 =>
      'Mau funcionamento do circuito do sensor de posição do comando';

  @override
  String get dtcDescriptionP0341 =>
      'Problema de faixa/desempenho do sensor de posição do comando';

  @override
  String get dtcDescriptionP0351 =>
      'Mau funcionamento do circuito primário/secundário da bobina de ignição A';

  @override
  String get dtcDescriptionP0352 =>
      'Mau funcionamento do circuito primário/secundário da bobina de ignição B';

  @override
  String get dtcDescriptionP0353 =>
      'Mau funcionamento do circuito primário/secundário da bobina de ignição C';

  @override
  String get dtcDescriptionP0354 =>
      'Mau funcionamento do circuito primário/secundário da bobina de ignição D';

  @override
  String get dtcDescriptionP0355 =>
      'Mau funcionamento do circuito primário/secundário da bobina de ignição E';

  @override
  String get dtcDescriptionP0356 =>
      'Mau funcionamento do circuito primário/secundário da bobina de ignição F';

  @override
  String get dtcDescriptionP0400 =>
      'Mau funcionamento do fluxo de recirculação dos gases de escape (EGR)';

  @override
  String get dtcDescriptionP0401 =>
      'Fluxo de recirculação dos gases de escape (EGR) insuficiente';

  @override
  String get dtcDescriptionP0402 =>
      'Fluxo de recirculação dos gases de escape (EGR) excessivo';

  @override
  String get dtcDescriptionP0403 =>
      'Mau funcionamento do circuito de controle da recirculação dos gases de escape (EGR)';

  @override
  String get dtcDescriptionP0404 =>
      'Problema de faixa/desempenho do circuito de controle da recirculação dos gases de escape (EGR)';

  @override
  String get dtcDescriptionP0410 =>
      'Mau funcionamento do sistema de injeção de ar secundário';

  @override
  String get dtcDescriptionP0411 =>
      'Fluxo incorreto detectado no sistema de injeção de ar secundário';

  @override
  String get dtcDescriptionP0412 =>
      'Mau funcionamento do circuito da válvula de comutação A do sistema de injeção de ar secundário';

  @override
  String get dtcDescriptionP0420 =>
      'Eficiência do sistema catalisador abaixo do limiar (Banco 1)';

  @override
  String get dtcDescriptionP0430 =>
      'Eficiência do sistema catalisador abaixo do limiar (Banco 2)';

  @override
  String get dtcDescriptionP0440 =>
      'Mau funcionamento do sistema de controle de emissões evaporativas';

  @override
  String get dtcDescriptionP0441 =>
      'Fluxo de purga incorreto no sistema de emissões evaporativas';

  @override
  String get dtcDescriptionP0442 =>
      'Vazamento detectado no sistema de emissões evaporativas (vazamento pequeno)';

  @override
  String get dtcDescriptionP0443 =>
      'Mau funcionamento do circuito da válvula de controle de purga do sistema de emissões evaporativas';

  @override
  String get dtcDescriptionP0446 =>
      'Mau funcionamento do circuito de controle de ventilação do sistema de emissões evaporativas';

  @override
  String get dtcDescriptionP0447 =>
      'Circuito de controle de ventilação do sistema de emissões evaporativas aberto';

  @override
  String get dtcDescriptionP0449 =>
      'Mau funcionamento do circuito da válvula/solenoide de ventilação do sistema de emissões evaporativas';

  @override
  String get dtcDescriptionP0451 =>
      'Problema de faixa/desempenho do sensor de pressão do sistema de emissões evaporativas';

  @override
  String get dtcDescriptionP0452 =>
      'Entrada baixa no circuito do sensor de pressão do sistema de emissões evaporativas';

  @override
  String get dtcDescriptionP0453 =>
      'Entrada alta no circuito do sensor de pressão do sistema de emissões evaporativas';

  @override
  String get dtcDescriptionP0455 =>
      'Vazamento detectado no sistema de emissões evaporativas (vazamento grande)';

  @override
  String get dtcDescriptionP0456 =>
      'Vazamento detectado no sistema de emissões evaporativas (vazamento muito pequeno)';

  @override
  String get dtcDescriptionP0480 =>
      'Mau funcionamento do circuito de controle da ventoinha de arrefecimento 1';

  @override
  String get dtcDescriptionP0500 =>
      'Mau funcionamento do sensor de velocidade do veículo';

  @override
  String get dtcDescriptionP0505 =>
      'Mau funcionamento do sistema de controle de marcha lenta';

  @override
  String get dtcDescriptionP0506 =>
      'RPM do sistema de marcha lenta mais baixa do que o esperado';

  @override
  String get dtcDescriptionP0507 =>
      'RPM do sistema de marcha lenta mais alta do que o esperado';

  @override
  String get dtcDescriptionP0508 =>
      'Sinal baixo no circuito do sistema de controle de marcha lenta';

  @override
  String get dtcDescriptionP0509 =>
      'Sinal alto no circuito do sistema de controle de marcha lenta';

  @override
  String get dtcDescriptionP0560 => 'Mau funcionamento da tensão do sistema';

  @override
  String get dtcDescriptionP0562 => 'Tensão do sistema baixa';

  @override
  String get dtcDescriptionP0563 => 'Tensão do sistema alta';

  @override
  String get dtcDescriptionP0603 =>
      'Erro de memória de retenção (KAM) do módulo de controle interno';

  @override
  String get dtcDescriptionP0605 =>
      'Erro de memória somente leitura (ROM) do módulo de controle interno';

  @override
  String get dtcDescriptionP0606 => 'Falha no processador ECM/PCM';

  @override
  String get dtcDescriptionP0700 =>
      'O módulo de controle da transmissão solicitou o acendimento da luz de falha — o código de falha em si está no módulo da transmissão e precisa ser lido separadamente';

  @override
  String get dtcDescriptionP0701 =>
      'Problema de faixa/desempenho do sistema de controle da transmissão';

  @override
  String get dtcDescriptionP0702 =>
      'Falha elétrica do sistema de controle da transmissão';

  @override
  String get dtcDescriptionP0705 =>
      'Mau funcionamento do circuito do sensor de faixa da transmissão';

  @override
  String get dtcDescriptionP0715 =>
      'Mau funcionamento do circuito do sensor de velocidade de entrada/turbina';

  @override
  String get dtcDescriptionP0720 =>
      'Mau funcionamento do circuito do sensor de velocidade de saída';

  @override
  String get dtcDescriptionP0730 => 'Relação de marcha incorreta';

  @override
  String get dtcDescriptionP0740 =>
      'Mau funcionamento do circuito da embreagem do conversor de torque';

  @override
  String get dtcDescriptionP0741 =>
      'Embreagem do conversor de torque travada na posição desacoplada';

  @override
  String get dtcDescriptionP0750 =>
      'Mau funcionamento do solenoide de mudança A';

  @override
  String get dtcDescriptionP0755 =>
      'Mau funcionamento do solenoide de mudança B';

  @override
  String get dtcDescriptionP2135 =>
      'Correlação de tensão dos sensores A/B de posição da borboleta';

  @override
  String get dtcDescriptionU0100 => 'Comunicação perdida com ECM/PCM';

  @override
  String get dtcDescriptionU0101 =>
      'Comunicação perdida com o módulo de controle da transmissão';

  @override
  String get dtcDescriptionU0121 =>
      'Comunicação perdida com o módulo de controle ABS';

  @override
  String get dtcDescriptionU0140 =>
      'Comunicação perdida com o módulo de controle da carroceria';

  @override
  String get dtcDescriptionU0155 =>
      'Comunicação perdida com o módulo de controle do painel de instrumentos';

  @override
  String get gaugeSkinCluster => 'Cluster';

  @override
  String get gaugeSkinClusterDescription =>
      'Parece um painel de instrumentos de fábrica. Ponteiro, escala de 270 graus, mostrador rebaixado.';

  @override
  String get gaugeSkinMinimal => 'Minimalista';

  @override
  String get gaugeSkinMinimalDescription =>
      'Meio arco, sem ponteiro, sem marcas. O número é o que você lê, não o movimento.';

  @override
  String get gaugeSkinTrack => 'Pista';

  @override
  String get gaugeSkinTrackDescription =>
      'Barra segmentada, sem suavização. O valor cai onde cai, sem nada no meio.';

  @override
  String get gaugeSkinClassic => 'Clássico';

  @override
  String get gaugeSkinClassicDescription =>
      'Escala impressa, números ao redor, um ponteiro que assenta lentamente como um relógio mecânico.';

  @override
  String get gaugeSkinNight => 'Noite';

  @override
  String get gaugeSkinNightDescription =>
      'Para dirigir à noite. Baixo brilho, arco raso, sem animação — exigindo o mínimo possível da sua atenção.';

  @override
  String get derivedAirflowSourceMaf => 'Sensor MAF';

  @override
  String get derivedAirflowSourceSpeedDensity => 'Estimativa speed-density';

  @override
  String get derivedAirflowSourceUnavailable => 'Massa de ar indisponível';

  @override
  String get derivedFuelSourceStoichiometric => 'Estimativa estequiométrica';

  @override
  String get derivedFuelSourceUnavailable =>
      'Vazão de combustível indisponível';

  @override
  String get telemetrySourceDemo => 'Simulador embutido';

  @override
  String get telemetrySourceRig => 'Bancada de teste';

  @override
  String get telemetrySourceFieldApp => 'Conexão do app de campo';

  @override
  String get fuelTypeGasoline => 'Gasolina';

  @override
  String get fuelTypeDiesel => 'Diesel';

  @override
  String get fuelTypeLpg => 'GLP';

  @override
  String get fuelTypeEthanolE85 => 'Etanol E85';

  @override
  String get drivetrainFwd => 'Tração dianteira';

  @override
  String get drivetrainRwd => 'Tração traseira';

  @override
  String get drivetrainAwd => 'Tração integral';

  @override
  String get assumptionFieldMass => 'Massa';

  @override
  String get assumptionFieldDragCoefficient => 'Cd';

  @override
  String get assumptionFieldFrontalArea => 'Área frontal';

  @override
  String get assumptionFieldRollingResistance => 'Resistência ao rolamento';

  @override
  String get assumptionFieldDrivetrainEfficiency =>
      'Eficiência do trem de força';

  @override
  String get assumptionFieldFuelType => 'Combustível';

  @override
  String get assumptionFieldStoichAfr => 'AFR';

  @override
  String get assumptionFieldFuelDensity => 'Densidade';

  @override
  String get assumptionFieldDisplacement => 'Cilindrada';

  @override
  String get assumptionFieldVolumetricEfficiency => 'VE';

  @override
  String get vehicleFieldOriginGenericDefault => 'padrão genérico';

  @override
  String get vehicleFieldOriginUserEntered => 'informado por você';

  @override
  String get vehicleFieldOriginOfficialRegistry => 'registro oficial';

  @override
  String get vehicleFieldOriginManufacturerPublication => 'dados do fabricante';

  @override
  String get vehicleFieldOriginScientificModel => 'coeficiente de modelo';

  @override
  String assumptionWithOrigin(String field, String value, String origin) {
    return '$field $value ($origin)';
  }

  @override
  String assumptionWithoutOrigin(String field, String value) {
    return '$field $value';
  }

  @override
  String get assumptionSeparator => '; ';

  @override
  String get datumFormulaHorsepower =>
      'wheelWatts = (m·a + ½ρ·Cd·A·v² + Crr·m·g)·v; engineHp = wheelHp / drivetrainEfficiency';

  @override
  String get datumFormulaFuelRate =>
      'L/h = (MAF g/s) / (AFR × densidade do combustível g/L) × 3600; MAF é PID 0110 ou speed-density (RPM × MAP × cilindrada × VE / T_K); L/100km = (L/h) / speed_kmh × 100';

  @override
  String get datumAssumptionsFromRecording =>
      'A estimativa usa as configurações do veículo como estavam quando isto foi gravado.';

  @override
  String adapterConcernFirmwareNeverReleasedSummary(String version) {
    return 'Informa firmware v$version, que nunca foi lançado';
  }

  @override
  String get adapterConcernFirmwareNeverReleasedDetail =>
      'A Elm Electronics nunca publicou esta versão, então o firmware neste adaptador não é o que ele afirma. Muitos desses ainda funcionam — mas a descrição que ele faz de si mesmo não é confiável, e vale a pena suspeitar dele primeiro quando algo não for lido.';

  @override
  String adapterConcernPpsRefusedSummary(String version) {
    return 'Afirma v$version, mas não conhece ATPPS, que o v1.1 já tinha';
  }

  @override
  String get adapterConcernPpsRefusedDetail =>
      'O resumo de parâmetros programáveis (ATPPS) existe desde o ELM327 v1.1, e até adaptadores de ponta como OBDLink o suportam. A versão que ele afirma e os comandos que realmente implementa não batem.';

  @override
  String get adapterConcernNoIdentitySummary =>
      'Não responde a AT@1, o comando de identidade do dispositivo desde a primeira versão';

  @override
  String get adapterConcernNoIdentityDetail =>
      'Este comando existe desde o ELM327 v1.0. Não respondê-lo significa que este chip implementa um conjunto de comandos menor do que qualquer firmware oficial.';

  @override
  String get telemetryReplaySampled =>
      'A prévia é amostrada; a exportação guarda todos os eventos registrados.';

  @override
  String get telemetryExportDisclosure =>
      'A exportação contém nomes de sinal, valores, horários de observação e de origem, tipo de transporte, protocolo, rótulos/unidades/fórmulas de PID congelados e as premissas da estimativa (massa, arrasto, cilindrada, combustível e parâmetros semelhantes). O JSON também pode conter seus próprios rótulos, unidades, fórmulas e definições congeladas completas. A exportação não contém o VIN, GPS, uma conta, o endereço do adaptador, o perfil completo do veículo nem o tráfego diagnóstico bruto.';

  @override
  String get connectTransportCancelled =>
      'A tentativa de conexão foi interrompida antes de terminar.';

  @override
  String get connectTransportWifiRouteNoNetwork =>
      'O telefone não está em nenhuma rede Wi-Fi, então não há rota até o adaptador. Conecte-se ao hotspot Wi-Fi do adaptador e tente de novo.';

  @override
  String get connectTransportWifiRouteAmbiguous =>
      'O telefone está em mais de uma rede Wi-Fi e nenhuma é claramente a do adaptador, então nenhuma foi escolhida. Desconecte as que não são do adaptador e tente de novo.';

  @override
  String get connectTransportWifiRouteRefused =>
      'O sistema se recusou a enviar esta conexão pelo Wi-Fi. O telefone está no Wi-Fi; não foi permitido usá-lo para isto.';

  @override
  String get connectTransportWifiRouteTimeout =>
      'O sistema não respondeu ao pedido para enviar esta conexão pelo Wi-Fi. Espere alguns segundos e tente de novo.';

  @override
  String get connectTransportWifiRouteUnclassified =>
      'A conexão não pôde ser enviada pelo Wi-Fi, por um motivo que o sistema não especificou. O erro completo está no registro abaixo.';

  @override
  String get connectTransportWifiHostUnreachable =>
      'Nada respondeu nesse endereço. Confira se o telefone está no hotspot Wi-Fi do adaptador — se o sistema perguntou se deve permanecer conectado sem internet, escolha permanecer. Desligar os dados móveis também pode ajudar.';

  @override
  String get connectTransportWifiConnectTimeout =>
      'Nada respondeu nesse endereço a tempo.';

  @override
  String get connectTransportWifiRouteRestoreFailed =>
      'A conexão funcionou, mas o roteamento de rede do telefone não pôde ser restaurado, então a conexão foi encerrada em vez de ser deixada alterada. Reinicie o app e tente de novo.';

  @override
  String get connectTransportBleLinkFailed =>
      'Não foi possível conectar ao adaptador. Confira se ele tem energia e está ao alcance.';

  @override
  String get connectTransportBleNoSerialCharacteristic =>
      'O dispositivo conectou, mas nenhuma porta serial foi encontrada nele, então pode não ser um adaptador ELM327.';

  @override
  String get connectTransportClassicAllTiersRefused =>
      'Não foi possível conectar ao adaptador. Emparelhe-o primeiro nas configurações de Bluetooth do sistema e confira se está plugado na tomada OBD com a ignição ligada.';

  @override
  String get connectTransportClassicConnectTimeout =>
      'O tempo de conexão com o adaptador esgotou. Ele ainda pode estar respondendo — espere alguns segundos em vez de tentar de novo imediatamente.';

  @override
  String get connectTransportSerialPortOpenFailed =>
      'Não foi possível abrir a porta serial. Confira se o sistema criou uma para este adaptador (COMx no Windows, /dev/rfcomm* no Linux) e se a ignição está ligada.';

  @override
  String get connectTransportSerialDroppedOnOpen =>
      'A porta serial abriu e fechou de novo imediatamente.';

  @override
  String get settingsManualCommandNotConnected =>
      'Nada está conectado, então o comando não foi enviado.';

  @override
  String get settingsManualCommandLinkDropped =>
      'A conexão com o adaptador caiu enquanto este comando estava em andamento, então nada o respondeu. Não se sabe se o adaptador recebeu o comando.';

  @override
  String get settingsManualCommandDisconnectedByApp =>
      'O app fechou a conexão enquanto este comando estava em andamento, então nada o respondeu. Não há nada de errado com o adaptador ou o veículo.';

  @override
  String get settingsManualCommandAdapterSilentOnResync =>
      'As respostas do adaptador tinham saído de sincronia com os comandos enviados a ele, e ele não respondeu à verificação que as colocaria de novo em sincronia, então a conexão foi encerrada. Conecte de novo antes de tentar outra vez.';

  @override
  String get settingsManualCommandLinkStoppedResponding =>
      'Nada chegou do adaptador por tanto tempo que a conexão foi encerrada. Ele ainda pode ter energia; o que se sabe é o silêncio.';

  @override
  String get settingsManualCommandWriteFailed =>
      'O comando não pôde ser entregue à conexão do adaptador. Não se sabe quanto dele chegou ao adaptador.';

  @override
  String get settingsManualCommandTimedOut =>
      'Nenhuma resposta chegou antes do limite de tempo. Confirme que o adaptador está conectado e a ignição ligada.';

  @override
  String get settingsManualCommandOperationRetired =>
      'Esta sessão terminou ou foi para segundo plano, então o comando não foi enviado.';

  @override
  String get settingsManualCommandRequestUnaddressable =>
      'Este pedido não pode ser endereçado no barramento que este veículo está usando, então não foi enviado. Tentar de novo não muda isso.';

  @override
  String get commandFailureBusJ1939 =>
      'Este barramento é SAE J1939 (veículos comerciais pesados e máquinas), não o protocolo diagnóstico OBD2 que este app lê, então esta consulta não pode ser lida.';

  @override
  String commandFailureUserCanFramingUnknown(
    String protocol,
    String parameter,
  ) {
    return 'Este adaptador está configurado no protocolo CAN definido pelo usuário $protocol, cujo enquadramento é decidido por $parameter. O adaptador não informou essa configuração, então o formato do barramento não pode ser confirmado e esta consulta não pode ser decodificada com segurança.';
  }

  @override
  String get commandFailureBusUndetermined =>
      'O protocolo do barramento do veículo ainda não foi determinado, então esta consulta não pode ser decodificada com segurança. Reconecte.';

  @override
  String get settingsManualCommandCustomFlowControlRejected =>
      'O adaptador recusou um comando personalizado de controle de fluxo, então o modo solicitado não foi aplicado e nenhuma medição foi produzida.';

  @override
  String get settingsManualCommandFlowControlRestoreFailed =>
      'O adaptador se recusou a restaurar o controle de fluxo padrão (ATFCSM0), então a varredura fica parada até você reconectar.';

  @override
  String get settingsManualCommandExtendedAddressingUnavailable =>
      'Endereçamento estendido não está disponível neste caminho ELM327.';

  @override
  String get settingsManualCommandRawIsoTpModeUnavailable =>
      'Remontagem ISO-TP visível ao host não está disponível neste caminho ELM327.';

  @override
  String get settingsManualCommandCanPriorityUnavailable =>
      'Programação de prioridade CAN não está disponível neste caminho ELM327.';

  @override
  String get settingsManualCommandCanReceiveFilterUnavailable =>
      'Filtragem de recepção CAN não está disponível neste caminho ELM327.';

  @override
  String get settingsManualCommandHeaderRestoreFailed =>
      'O adaptador se recusou a restaurar o cabeçalho (ATSH), então a varredura fica parada até você reconectar.';

  @override
  String get manualCommandRefusedEmpty =>
      'Nada foi digitado, então nada foi enviado.';

  @override
  String get manualCommandRefusedMoreThanOneCommand =>
      'Este texto traz uma quebra de linha ou outro caractere de controle, o que envia mais de um comando de uma vez. O adaptador separa comandos por quebra de linha, então o segundo pularia todas as verificações feitas aqui — inclusive a que se recusa a limpar códigos de falha. Envie um comando por vez.';

  @override
  String manualCommandRefusedAdapterStateWouldChange(
    Object command,
    Object allowed,
  ) {
    return 'Esta caixa aceita perguntas, não comandos que mudam o que o adaptador é. “$command” mudaria o estado do adaptador enquanto o modelo que o app tem dele permaneceria como estava — as leituras depois disso poderiam vir de outro controlador, sem nada na tela dizer isso.\nConsultas que você pode enviar: $allowed.';
  }

  @override
  String get manualCommandRefusedClearHasItsOwnButton =>
      'Para limpar códigos de falha, use o botão Limpar na tela de códigos de falha. Enviado daqui, pularia a confirmação, a verificação de cobertura e a validação da resposta, e chegaria só ao único controlador selecionado no momento.';

  @override
  String manualCommandRefusedCharactersNoObdCommandHas(Object command) {
    return 'O comando “$command” contém caracteres que um comando OBD nunca tem. Esta caixa aceita códigos de serviço e parâmetros hexadecimais — 0100, 03, 2211A6 — ou uma consulta ao adaptador começando com AT.';
  }

  @override
  String manualCommandRefusedNotAReadOnlyQuery(Object command, Object allowed) {
    return '“$command” não é um comando que esta caixa conhece. Ela aceita consultas somente leitura (Mode $allowed) e consultas ao adaptador.';
  }

  @override
  String commandFailureQueryHeaderRefused(Object header) {
    return 'O adaptador se recusou a direcionar este pedido ao controlador $header, então o pedido não foi enviado. Se fosse mantido o endereço que o adaptador realmente está usando, a resposta viria de um controlador que não foi consultado.';
  }

  @override
  String commandFailureWholeVehicleHeaderRefused(Object address) {
    return 'O adaptador se recusou a mudar para o endereço $address, que é o que uma pergunta feita ao veículo inteiro precisa usar. Sem isso, as respostas não podem ser associadas aos controladores que as enviaram, então o pedido não foi feito.';
  }

  @override
  String commandFailureLegacyScanWouldBePartial(Object installed) {
    return 'Este veículo usa um barramento mais antigo sem endereço padrão que alcance todos os controladores, e o adaptador está definido no momento para o controlador $installed. Uma varredura teria coberto só esse controlador, mas seria apresentada como se fosse do veículo inteiro, então não foi enviada. Reconecte e escaneie de novo.';
  }

  @override
  String get pidFormulaEmpty => 'A fórmula está vazia.';

  @override
  String get pidFormulaEmptySubExpression =>
      'Parte da fórmula está vazia — um operador sem nada depois, ou parênteses sem nada dentro.';

  @override
  String get pidFormulaUnbalancedParentheses =>
      'Os parênteses não batem: cada ( precisa de um ) de fechamento.';

  @override
  String pidFormulaUnparsableTerm(String term) {
    return '“$term” não é um número, um operador nem um nome que este editor entende.';
  }

  @override
  String get pidFormulaFunctionNestingTooDeep =>
      'ABS(), LOG10(), LOG() e SQRT() estão aninhados demais para avaliar. Simplifique a fórmula.';

  @override
  String get pidFormulaParenthesisNestingTooDeep =>
      'Os parênteses estão aninhados demais para avaliar. Simplifique a fórmula.';

  @override
  String get pidFormulaDivisionByZero => 'A fórmula divide por zero.';

  @override
  String get pidFormulaModuloByZero => 'A fórmula calcula resto módulo zero.';

  @override
  String pidFormulaLog10NonPositiveArgument(double argument) {
    return 'LOG10 precisa de um argumento maior que 0, e este resultou em $argument.';
  }

  @override
  String pidFormulaLogNonPositiveArgument(double argument) {
    return 'LOG precisa de um argumento maior que 0, e este resultou em $argument.';
  }

  @override
  String pidFormulaSqrtNegativeArgument(double argument) {
    return 'SQRT precisa de um argumento de 0 ou maior, e este resultou em $argument.';
  }

  @override
  String get pidFormulaResultNotFinite =>
      'A aritmética não produziu um número utilizável, então não há leitura para mostrar.';

  @override
  String pidFormulaByteBeyondResponse(String letter, int count) {
    return 'A fórmula se refere ao byte $letter, mas a resposta trouxe só $count bytes.';
  }

  @override
  String get pidFormulaBaroControllerUnknown =>
      'BARO não pode ser usado aqui, porque não se sabe de qual controlador é a pressão ambiente pretendida.';

  @override
  String get pidFormulaBaroTwoDefinitions =>
      'Duas definições fornecem pressão ambiente, então o valor poderia vir de qualquer uma delas e nenhuma pode ser usada. Remova um dos medidores que medem pressão ambiente.';

  @override
  String get pidFormulaBaroNotYetMeasured =>
      'A pressão ambiente ainda não foi lida, então isto não pode ser calculado.';

  @override
  String get pidFormulaBaroMeasurementStale =>
      'A leitura de pressão ambiente está desatualizada, então isto não pode ser calculado.';

  @override
  String get pidFormulaBaroParenFormUnsupported =>
      'BARO() é o barômetro Android / baro da ECU em psi, que este dialeto não implementa. Use BARO sem parênteses para a pressão ambiente em cache.';

  @override
  String get pidFormulaInt16Unclaimed =>
      'INT16 ainda não tem uma interpretação definida neste dialeto: a wiki diz que pode substituir (A*255)+B, o que não é (A*256)+B. Escreva uma dessas identidades explicitamente.';

  @override
  String pidFormulaTimeWindowUnsupported(String term) {
    return '$term é uma função Torque de atraso, média ou totalizer que este dialeto não implementa, então não pode ser avaliada aqui. Não é 0 e não é MIN ou MAX.';
  }

  @override
  String pidFormulaDependencyControllerUnknown(String reference) {
    return '$reference não pode ser resolvido aqui, porque não se sabe a qual controlador esse PID pertence.';
  }

  @override
  String pidFormulaDependencyTwoDefinitions(String key) {
    return 'Duas definições decodificam $key, então o valor poderia vir de qualquer uma delas e nenhuma pode ser usada. Mude uma delas para outro mode+PID. Observação: os PIDs de que as estimativas precisam (010B, 010C, 010D) são sempre lidos, então tirar um medidor do painel não os interrompe.';
  }

  @override
  String pidFormulaDependencyNotYetMeasured(String key) {
    return 'Ainda não foi lido nenhum valor utilizável para $key.';
  }

  @override
  String get pidFormulaUnidentified =>
      'Esta fórmula não pode ser avaliada, e o editor não tem motivo mais específico para isso.';

  @override
  String get pidRejectionMalformedModeAndPid =>
      'Não é um mode+PID válido: só caracteres hexadecimais, em pares de dígitos que formam bytes completos.';

  @override
  String pidRejectionServiceNotReadOnly(String service, String services) {
    return 'O serviço $service não é uma consulta somente leitura e não deve ser enviado ao veículo repetidamente. Só $services são permitidos — dados atuais, quadro congelado, informações do veículo e ReadDataByIdentifier.';
  }

  @override
  String get pidRejectionFreezeFrameNeedsFrame =>
      'Uma consulta de quadro congelado precisa de dois bytes, o PID e o número do quadro — por exemplo 020500 (PID 05, quadro 0).';

  @override
  String get pidRejectionIdentifierNeedsTwoBytes =>
      'ReadDataByIdentifier precisa de um identificador de dois bytes — por exemplo 221101.';

  @override
  String pidRejectionIdentifierWrongLength(String service, int bytes) {
    return 'Uma consulta do serviço $service precisa de um identificador de $bytes bytes.';
  }

  @override
  String get pidRejectionNameRequired => 'Informe um nome.';

  @override
  String pidRejectionInvalidHeader(String text) {
    return '“$text” não é um cabeçalho válido: 3 dígitos para CAN de 11 bits, 6 para os protocolos legados, 8 para CAN de 29 bits.';
  }

  @override
  String get pidRejectionBoundsRequired =>
      'Preencha as duas extremidades da faixa do medidor.';

  @override
  String pidRejectionMinNotANumber(String text) {
    return 'O limite inferior “$text” não é um número válido.';
  }

  @override
  String pidRejectionMaxNotANumber(String text) {
    return 'O limite superior “$text” não é um número válido.';
  }

  @override
  String get pidRejectionMinNotFinite =>
      'O limite inferior tem de ser um número finito.';

  @override
  String get pidRejectionMaxNotFinite =>
      'O limite superior tem de ser um número finito.';

  @override
  String pidRejectionRedlineNotANumber(String text) {
    return 'O início da zona vermelha “$text” não é um número válido.';
  }

  @override
  String get pidRejectionRedlineNotFinite =>
      'O início da zona vermelha tem de ser um número finito.';

  @override
  String get pidRejectionMaxNotAboveMin =>
      'O limite superior tem de ser maior que o limite inferior.';

  @override
  String pidImportMalformedCsv(String detail) {
    return 'Este arquivo não pôde ser lido como CSV: $detail';
  }

  @override
  String get pidImportNoRows => 'O arquivo não tem linhas.';

  @override
  String pidImportDuplicateHeaderColumns(String columns) {
    return 'A linha de cabeçalho nomeia a mesma coluna duas vezes: $columns. Não há como saber qual usar, então corrija o arquivo primeiro.';
  }

  @override
  String pidImportMissingRequiredColumns(String columns, String required) {
    return 'A linha de cabeçalho está sem colunas obrigatórias: $columns. $required são todas necessárias.';
  }

  @override
  String pidImportRowTooFewColumns(int line) {
    return 'Linha $line: células insuficientes — nome, nome curto, PID e fórmula são o mínimo.';
  }

  @override
  String pidImportRowInvalidModeAndPid(int line, String text) {
    return 'Linha $line: “$text” não é um mode+PID válido (só caracteres hexadecimais, em pares de dígitos que formam bytes completos).';
  }

  @override
  String pidImportRowEmptyEquation(int line) {
    return 'Linha $line: a célula da fórmula está vazia.';
  }

  @override
  String pidImportRowRejected(int line, String reason) {
    return 'Linha $line: $reason';
  }

  @override
  String pidImportRowRangeDefaulted(int line, double min, double max) {
    return 'Linha $line: a faixa do medidor estava em branco, então $min–$max foi aplicado. Confira se esta escala serve para este sensor.';
  }

  @override
  String get pidImportNothingImportable =>
      'O arquivo tem linhas, mas nenhuma delas é uma definição de PID.';

  @override
  String get dtcCategoryNoAnswer =>
      'Esta categoria não respondeu. Escaneie de novo.';

  @override
  String get dtcCategoryError =>
      'Esta categoria não pôde ser lida. O erro completo está na transcrição.';

  @override
  String get dtcCategoryDisconnected =>
      'A conexão caiu enquanto esta categoria estava sendo lida.';

  @override
  String get dtcCategoryPending =>
      'Um controlador recebeu o pedido e ainda está processando. Espere e escaneie de novo — isto não é uma recusa.';

  @override
  String get dtcCategoryUnattributed =>
      'Códigos foram retornados, mas os cabeçalhos de resposta estavam desativados, então não se sabe quais controladores responderam. Trate isto como parcial, não como um resultado limpo.';

  @override
  String dtcCategorySilentControllers(int count, String controllers) {
    return '$count controlador(es) não responderam a esta consulta ($controllers). As respostas que chegaram são válidas, mas isto não pode valer como resultado do veículo inteiro.';
  }

  @override
  String dtcCategoryUnresolvedSources(int count, String addresses) {
    return '$count resposta(s) não puderam ser atribuídas a um controlador ($addresses). Os códigos que foram lidos ainda são válidos, mas isto não pode valer como resultado do veículo inteiro. Escaneie de novo.';
  }

  @override
  String dtcCategoryPendingControllers(int count, int answered) {
    return '$count controlador(es) ainda estão processando este pedido ($answered já responderam). O resultado está incompleto. Espere e escaneie de novo.';
  }

  @override
  String dtcCategoryRefusedControllers(int refused, int answered) {
    return '$refused controlador(es) recusaram ($answered responderam). Esta varredura não cobre o veículo inteiro.';
  }

  @override
  String dtcCategoryUnrecognisedResponses(int count, int answered) {
    return '$count resposta(s) não puderam ser lidas ($answered responderam). O restante ainda é válido, mas esta varredura está incompleta.';
  }

  @override
  String dtcCategoryMilCountMismatch(
    String controller,
    int claimed,
    int observed,
  ) {
    return '$controller informou $claimed códigos de falha confirmados, mas esta varredura só leu $observed. Confie na luz do painel e procure uma oficina.';
  }

  @override
  String dtcCategoryMilLitNoCodes(String controller) {
    return '$controller informou que o indicador de mau funcionamento está aceso, mas nenhum dos seus códigos de falha foi lido. Confie na luz do painel e procure uma oficina.';
  }

  @override
  String dtcCategoryMilDisagreement(String controllers) {
    return 'O próprio status do veículo não bate com os códigos de falha que foram lidos ($controllers). Confie na luz do painel e procure uma oficina.';
  }

  @override
  String get connectPairedListFailed =>
      'A lista de Bluetooth emparelhados não pôde ser lida. Confira se o Bluetooth está ligado e tente de novo.';

  @override
  String get connectBleScanUnavailable =>
      'O Bluetooth não está utilizável agora. Espere um momento e busque de novo.';

  @override
  String get connectBleScanBluez =>
      'Nenhum serviço Bluetooth BlueZ/D-Bus utilizável foi encontrado. Instale e inicie o serviço bluetooth e tente de novo.';

  @override
  String get connectBleScanUnclassified => 'A busca BLE falhou.';

  @override
  String dtcClearNrcConditions(String controller) {
    return '$controller recusou a limpeza porque o estado do veículo não permite. A maioria dos controladores não limpa com o motor ligado. Ligue a ignição com o motor parado e tente de novo.';
  }

  @override
  String dtcClearNrcUnsupported(String controller) {
    return '$controller não oferece limpeza Mode 04. Pode ser necessário equipamento do fabricante ou da concessionária.';
  }

  @override
  String dtcClearNrcBusy(String controller) {
    return '$controller está ocupado. Espere e tente de novo.';
  }

  @override
  String dtcClearNrcSecurity(String controller) {
    return '$controller exige acesso de segurança antes de limpar. É necessário equipamento do fabricante ou da concessionária.';
  }

  @override
  String dtcClearNrcOther(String controller, String code) {
    return '$controller recusou a limpeza (código de motivo $code). Espere e tente de novo.';
  }

  @override
  String dtcClearSilentControllers(int count, String controllers) {
    return '$count controlador(es) não responderam à limpeza ($controllers). Os controladores que responderam limparam; outros ainda podem ter códigos. Escaneie de novo. Não envie outra limpeza.';
  }

  @override
  String dtcClearUnresolvedSources(int count, String addresses) {
    return '$count resposta(s) desta varredura não puderam ser atribuídas ($addresses), então não se sabe quais controladores uma limpeza alcançaria. Escaneie de novo; se esse endereço não aparecer de novo, reconecte antes de tentar.';
  }

  @override
  String dtcClearUnresolvedSourcesDoNotRepeat(int count, String addresses) {
    return '$count resposta(s) na resposta da limpeza não puderam ser atribuídas ($addresses). Não envie outra limpeza. Escaneie de novo para ver quais códigos restam.';
  }

  @override
  String dtcClearNrcConditionsDoNotRepeat(String controller) {
    return '$controller recusou a limpeza porque o estado do veículo não permite. A maioria dos controladores não limpa com o motor ligado. Ligue a ignição com o motor parado e escaneie de novo para ver quais códigos restam. Não envie outra limpeza global — uma segunda pode reiniciar a prontidão de emissões em um controlador que pode já ter limpo.';
  }

  @override
  String dtcClearNrcUnsupportedDoNotRepeat(String controller) {
    return '$controller não oferece limpeza Mode 04. Pode ser necessário equipamento do fabricante ou da concessionária. Não envie outra limpeza global — uma segunda pode reiniciar a prontidão de emissões em um controlador que pode já ter limpo. Escaneie de novo para ver quais códigos restam.';
  }

  @override
  String dtcClearNrcBusyDoNotRepeat(String controller) {
    return '$controller está ocupado. Não envie outra limpeza global — uma segunda pode reiniciar a prontidão de emissões em um controlador que pode já ter limpo. Escaneie de novo para ver quais códigos restam.';
  }

  @override
  String dtcClearNrcSecurityDoNotRepeat(String controller) {
    return '$controller exige acesso de segurança antes de limpar. É necessário equipamento do fabricante ou da concessionária. Não envie outra limpeza global — uma segunda pode reiniciar a prontidão de emissões em um controlador que pode já ter limpo.';
  }

  @override
  String dtcClearNrcOtherDoNotRepeat(String controller, String code) {
    return '$controller recusou a limpeza (código de motivo $code). Não envie outra limpeza global — uma segunda pode reiniciar a prontidão de emissões em um controlador que pode já ter limpo. Escaneie de novo para ver quais códigos restam.';
  }

  @override
  String get sharePolicyDenied =>
      'A conexão ou o estado de condução atuais não permitem exportar.';

  @override
  String get shareSafetyChanged =>
      'O estado mudou enquanto a exportação era preparada, então o compartilhamento não foi aberto.';

  @override
  String get shareSizeLimit => 'A exportação ultrapassa o limite de 32 MiB.';

  @override
  String get shareStagingBusy =>
      'Um arquivo de compartilhamento anterior ainda está no período de retenção. Tente de novo mais tarde.';

  @override
  String get shareCleanupRequired =>
      'A área de preparação de compartilhamento precisa ser verificada após uma reinicialização.';

  @override
  String get shareSpaceUnknown =>
      'Não foi possível confirmar o espaço livre de que o arquivo de compartilhamento precisa.';

  @override
  String get shareNoSpace =>
      'Não há armazenamento suficiente para preparar o arquivo de compartilhamento.';

  @override
  String get shareHandoffFailed =>
      'O arquivo está pronto, mas o painel de compartilhamento do sistema não pôde ser aberto.';

  @override
  String get shareStorageFailure =>
      'Ocorreu um erro de armazenamento ao preparar ou registrar o compartilhamento.';

  @override
  String shareTelemetrySubject(String sessionId) {
    return 'Registro OBD local $sessionId';
  }

  @override
  String shareRawTranscriptSubject(String stamp) {
    return 'Log de transporte Telltale $stamp';
  }

  @override
  String get shareRecoveredTranscriptSubject =>
      'Log de transporte Telltale (última conexão)';

  @override
  String get sharePidCsvSubject => 'Definições de PID personalizadas Telltale';

  @override
  String get shareTorqueSubsetCsvSubject =>
      'Definições de PID compatíveis com Torque';

  @override
  String get shareHumanReportCsvSubject =>
      'Relatório de PIDs Telltale para leitura';

  @override
  String get transcriptExportUnidentified => 'A exportação falhou.';

  @override
  String get handshakeNoteUnexpected =>
      'Esta etapa falhou com um erro inesperado. O erro completo está na transcrição.';

  @override
  String pidFormulaUnsupportedConstruct(String term) {
    return '$term é uma função Torque que este dialeto não implementa, então a fórmula não pode ser avaliada aqui.';
  }

  @override
  String pidImportRowFormulaRejected(int line, String reason) {
    return 'Linha $line: $reason';
  }

  @override
  String get telemetryHistoryNeedsForeground =>
      'Volte ao Telltale antes de continuar.';

  @override
  String get telemetrySessionPolicyChanged =>
      'O estado de condução ou de conexão mudou durante esta operação.';

  @override
  String get telemetrySessionInvalidId => 'Este id de gravação não é válido.';

  @override
  String get telemetrySessionNotFound =>
      'Esta gravação local não foi encontrada.';

  @override
  String get telemetrySessionStorageFailed =>
      'Uma operação de armazenamento local falhou.';

  @override
  String get telemetrySessionShareFailed =>
      'Não foi possível preparar ou abrir o compartilhamento.';

  @override
  String get pidMutationPersistFailed =>
      'A lista de PIDs personalizados não pôde ser salva. Nada foi alterado.';

  @override
  String get powertrainAuthorizeYearOutOfRange =>
      'Esse ano-modelo está fora da faixa de anos documentada neste perfil.';

  @override
  String get connectionLayerTransport => 'Transporte';

  @override
  String get connectionLayerProtocol => 'Protocolo';

  @override
  String get connectionLayerEcu => 'Respostas da ECU';

  @override
  String get connectionLayerEvidence => 'Evidência';

  @override
  String get connectionLayerUnknown => 'Desconhecido';

  @override
  String get connectionLayerNotObserved => 'Não observado';

  @override
  String get connectionLayerObserved => 'Observado';

  @override
  String get connectionLayerAnswered => 'Respondeu';

  @override
  String get connectionLayerSoftware => 'Software';

  @override
  String get connectionLayerDemo => 'Demo';

  @override
  String get connectionLayerBle => 'Bluetooth LE';

  @override
  String get connectionLayerClassic => 'Bluetooth Classic';

  @override
  String get connectionLayerWifi => 'Wi-Fi';

  @override
  String connectionLayerRequestedObserved(String requested, String observed) {
    return 'pedido $requested, estabelecido $observed';
  }

  @override
  String get connectionLayerKwpSubtypeUnknown =>
      'KWP, 5-baud vs fast não distinguidos';

  @override
  String get connectionFailureOpenSettings => 'Abrir configurações do sistema.';

  @override
  String get connectionFailureTurnRadioOn => 'Ligue o Bluetooth.';

  @override
  String get connectionFailureCheckDistanceOrPower =>
      'O adaptador pode estar fora de alcance ou sem energia. Isso é uma causa possível, não um achado.';

  @override
  String get connectionFailureCheckIgnitionProtocolAdapter =>
      'Verifique a ignição, o protocolo ou a capacidade do adaptador. Silêncio não prova que o veículo não tem OBD.';

  @override
  String get connectionFailureRetryOrAuto =>
      'Tente de novo, ou defina o protocolo como Auto.';

  @override
  String get connectionFailureKeepInvalidAndExport =>
      'A resposta é inválida. Mantenha-a inválida e exporte o diagnóstico limitado; não é uma leitura.';

  @override
  String get settingsCatalogMarketCa => 'Canadá (NRCan)';

  @override
  String get settingsCaPickerTitle => 'Catálogo oficial de veículos do Canadá';

  @override
  String settingsCaPickerScope(int firstYear, int lastYear) {
    return 'Somente linhas de Fuel Consumption Ratings do mercado canadense para $firstYear–$lastYear. ICE, elétrico a bateria e híbrido plug-in permanecem classes separadas. Uma coincidência nos nomes de marca/modelo não é uma configuração EPA nem de Taiwan.';
  }

  @override
  String get settingsCaMotorNotPower =>
      'Potência do motor em quilowatts não é potência nas rodas e não é aplicada.';

  @override
  String get settingsCaClassIce => 'ICE';

  @override
  String get settingsCaClassBev => 'BEV';

  @override
  String get settingsCaClassPhev => 'PHEV';

  @override
  String settingsCaWillApplyOnly(String fields) {
    return 'Só $fields serão aplicados. kW do motor, consumo de combustível, autonomia, CO2, VE, Cd, área frontal, Crr e eficiência da transmissão permanecem não resolvidos.';
  }

  @override
  String get serviceRecipesTitle =>
      'Procedimentos de serviço e diagnóstico ativo';

  @override
  String get serviceRecipesSubtitle =>
      'Procedimentos de serviço com referência a normas e descoberta de recursos sem acionamento';

  @override
  String get serviceRecipesSafetyBannerTitle =>
      'Zero candidatos para veículos reais';

  @override
  String get serviceRecipesSafetyBannerBody =>
      'O acionamento físico em veículos reais é estritamente proibido (0 veículos qualificados). Os procedimentos disponíveis são apenas casos de teste para simulação.';

  @override
  String get serviceRecipesDiscoverySection =>
      'Descoberta Mode 08 sem acionamento';

  @override
  String get serviceRecipesDiscoveryDescription =>
      'Consulta os IDs de teste básicos padrão (\$00, \$20, ...) pelo CAN sem acionar nenhum componente.';

  @override
  String get serviceRecipesDiscoveryButton =>
      'Descobrir TIDs Mode 08 suportados';

  @override
  String get serviceRecipesDiscovering => 'Consultando TIDs suportados...';

  @override
  String serviceRecipesDiscoverySuccess(String tids) {
    return 'Mode 08 é suportado pela ECU. TIDs suportados: $tids';
  }

  @override
  String get serviceRecipesDiscoveryUnsupported =>
      'Mode 08 não é suportado por esta ECU';

  @override
  String serviceRecipesDiscoveryUnknown(String reason) {
    return 'O suporte a Mode 08 é desconhecido: $reason';
  }

  @override
  String serviceRecipesDiscoveryPartialWarning(String reason, String blocks) {
    return 'Descoberta parcialmente concluída ($reason). Blocos não concluídos: $blocks. Observação: Não encontrado não significa sem suporte.';
  }

  @override
  String get serviceRecipesCatalogSection =>
      'Procedimentos de serviço disponíveis';

  @override
  String get serviceRecipesSimulationBadge => 'Pronto para Simulação';

  @override
  String get serviceRecipesLiveBlockedBadge =>
      'Uso real bloqueado (0 candidatos)';

  @override
  String serviceRecipesStandard(String standard) {
    return 'Padrão: $standard';
  }

  @override
  String serviceRecipesEcuHeader(String header) {
    return 'Cabeçalho ECU: $header';
  }

  @override
  String serviceRecipesHash(String hash) {
    return 'Hash Canônico: $hash';
  }

  @override
  String get serviceRecipesDetailTitle => 'Detalhes do procedimento de serviço';

  @override
  String get serviceRecipesPreconditions => 'Pré-condições de Segurança';

  @override
  String get serviceRecipesRecovery => 'Comando de Recuperação';

  @override
  String get serviceRecipesClose => 'Fechar';

  @override
  String get serviceRecipesDiscoveryRequiresCan =>
      'Requer uma conexão ativa no barramento CAN OBD-II.';

  @override
  String serviceRecipesLoadError(String error) {
    return 'Erro ao carregar procedimentos de serviço: $error';
  }

  @override
  String get serviceRecipesNoPreconditions => 'Nenhuma';

  @override
  String get settingsServiceRecipesEntry =>
      'Procedimentos de serviço e testes ativos';

  @override
  String get settingsServiceRecipesDesc =>
      'Inspecionar procedimentos de serviço de oficina e descobrir testes Mode 08 suportados';

  @override
  String get mode08ReasonUnheaderedLimitation =>
      'Atribuição de origem e cobertura não confirmadas: respostas sem cabeçalho não estabelecem identidade de ECU entre blocos';

  @override
  String mode08ReasonNoResponseWithEcu(
    String block,
    String ecu,
    String marker,
  ) {
    return 'Sem resposta no bloco $block de $ecu: $marker';
  }

  @override
  String mode08ReasonNoResponse(String block, String marker) {
    return 'Sem resposta no bloco $block: $marker';
  }

  @override
  String mode08ReasonNegativeWithEcu(String block, String ecu, String nrc) {
    return 'Resposta negativa no bloco $block de $ecu (NRC $nrc)';
  }

  @override
  String mode08ReasonNegative(String block, String nrc) {
    return 'Resposta negativa no bloco $block (NRC $nrc)';
  }

  @override
  String mode08ReasonMalformedWithEcu(
    String block,
    String ecu,
    String details,
  ) {
    return 'Resposta malformada no bloco $block de $ecu: $details';
  }

  @override
  String mode08ReasonMalformed(String block, String details) {
    return 'Resposta malformada no bloco $block: $details';
  }

  @override
  String mode08ReasonTimeout(String block) {
    return 'Tempo esgotado na consulta do bloco $block';
  }

  @override
  String get mode08ReasonBudgetExceeded =>
      'Limite da descoberta atingido antes de consultar todos os blocos';

  @override
  String get mode08ReasonSessionDisconnected =>
      'Sessão desconectada ou substituída durante a descoberta';

  @override
  String mode08ReasonUnqueriedAnnounced(String blocks) {
    return 'Blocos não consultados anunciados pelas ECUs: $blocks';
  }

  @override
  String get mode08ReasonRequiresCanBus =>
      'A descoberta de recursos Mode 08 requer um barramento CAN OBD-II identificado';

  @override
  String get mode08ReasonUnexpectedExecution =>
      'Resposta de execução inesperada para consulta de TID suportado';

  @override
  String get pidDetailEmptyTitle => 'Selecione um PID';

  @override
  String get pidDetailEmptyBody =>
      'Escolha um PID na lista para inspecionar sua definição e status ao vivo.';

  @override
  String get pidDetailRangeLabel => 'Faixa';

  @override
  String get pidDetailPriorityLabel => 'Prioridade';

  @override
  String pidDetailHeaderDefault(String header) {
    return 'Padrão ($header)';
  }

  @override
  String get dtcSystemOverview => 'Visão geral do sistema';

  @override
  String get dtcPartialObservationBadge => 'Varredura parcial';

  @override
  String get dtcPartialObservationBody =>
      'Este código de falha foi lido, mas a varredura desta categoria não foi concluída em todos os controladores.';

  @override
  String get dtcLinkedFreezeFrameTitle => 'Quadro congelado associado';

  @override
  String get dtcNoLinkedFreezeFrame =>
      'Esta varredura não tem quadro congelado que possa ser associado com segurança a este código de falha e controlador.';

  @override
  String get performanceGuideTitle => 'Guia de corrida de aceleração';

  @override
  String get performanceGuideStep1 =>
      '1. Escolha uma velocidade-alvo e arme o cronômetro';

  @override
  String get performanceGuideStep2 =>
      '2. Pare o veículo por completo e espere até a corrida estar pronta';

  @override
  String get performanceGuideStep3 =>
      '3. Comece a acelerar; a contagem inicia automaticamente quando o movimento é detectado';

  @override
  String get performanceGuideStep4 =>
      '4. Alcance a velocidade-alvo para concluir a corrida';

  @override
  String get performanceRecordingTrace =>
      'Acelerando... gravando traçado de velocidade';

  @override
  String get performanceNoAnalysisTitle => 'Sem dados de análise';

  @override
  String get performanceNoAnalysisBody =>
      'Esta corrida parou antes de haver amostras de velocidade suficientes para montar um traçado ou resultado de parciais.';

  @override
  String get connectActivityReconnectingAutomatically =>
      'O adaptador parou de responder. Reconectando automaticamente…';

  @override
  String get connectActivityWaitingForAdapter =>
      'A conexão Bluetooth caiu. Aguardando o adaptador voltar…';

  @override
  String backgroundMonitoringTitle(String duration) {
    return 'Monitoramento em segundo plano, $duration';
  }

  @override
  String backgroundMonitoringReadings(int readings, String seconds) {
    return 'Leituras: $readings · maior intervalo: $seconds s';
  }

  @override
  String backgroundMonitoringLinks(int drops, int returns) {
    return 'Quedas do Bluetooth: $drops · reconexões: $returns';
  }

  @override
  String backgroundMonitoringNoVehicleData(int minutes) {
    return 'O veículo não enviou dados por $minutes minutos, então a leitura foi interrompida.';
  }

  @override
  String get backgroundMonitoringNotRestored =>
      'A conexão terminou e não foi restabelecida.';

  @override
  String get ecuStudioRomExportFilesHeading => 'Arquivos exportados neste app';

  @override
  String get ecuStudioRomExportFilesNotice =>
      'Os arquivos exportados ficam no armazenamento privado deste app até você excluí-los. \"Salvar uma cópia\" entrega um arquivo ao local que você escolher na caixa de diálogo do sistema. Uma imagem ROM editada faz parte dos seus dados privados: uma cópia salva em uma pasta na nuvem sai deste telefone.';

  @override
  String get ecuStudioLoggerExportFilesHeading =>
      'Registros exportados neste app';

  @override
  String get ecuStudioLoggerExportFilesNotice =>
      'Os registros exportados ficam no armazenamento privado deste app até você excluí-los. \"Salvar uma cópia\" entrega um arquivo CSV ao local que você escolher na caixa de diálogo do sistema: os valores registrados e o ID da ECU, se você o incluiu. Uma cópia salva em uma pasta na nuvem sai deste telefone.';

  @override
  String get ecuStudioExportFilesLoading =>
      'Lendo a lista de arquivos exportados.';

  @override
  String get ecuStudioExportFilesListFailed =>
      'Não foi possível ler a lista de arquivos exportados.';

  @override
  String get ecuStudioExportFilesEmpty =>
      'Não há arquivos exportados guardados neste app.';

  @override
  String ecuStudioExportFilesMore(int shown, int total) {
    return 'Mostrando os $shown arquivos mais recentes de $total.';
  }

  @override
  String ecuStudioExportFileSize(int count) {
    return 'Tamanho em bytes: $count';
  }

  @override
  String get ecuStudioExportFileSaveCopy => 'Salvar uma cópia';

  @override
  String ecuStudioExportFileSaveCopyOf(String name) {
    return 'Salvar uma cópia de $name';
  }

  @override
  String get ecuStudioExportFileDelete => 'Excluir';

  @override
  String ecuStudioExportFileDeleteOf(String name) {
    return 'Excluir $name deste app';
  }

  @override
  String get ecuStudioExportDeleteTitle => 'Excluir deste app?';

  @override
  String ecuStudioExportDeleteBody(String name) {
    return '$name será removido do armazenamento deste app. As cópias que você salvou em outro lugar não são afetadas. Isso não pode ser desfeito.';
  }

  @override
  String get ecuStudioExportDeleteCancel => 'Cancelar';

  @override
  String get ecuStudioExportDeleteConfirm => 'Excluir';

  @override
  String ecuStudioExportCopySaved(String name) {
    return 'Uma cópia de $name foi salva no local escolhido.';
  }

  @override
  String ecuStudioExportCopyCancelled(String name) {
    return 'Nenhuma cópia de $name foi salva: a caixa de diálogo foi fechada sem escolher um local.';
  }

  @override
  String ecuStudioExportCopyFailed(String name) {
    return 'Não foi possível salvar uma cópia de $name. Se a caixa de diálogo criou um arquivo, ele pode estar vazio ou incompleto.';
  }

  @override
  String ecuStudioExportUnreadable(String name) {
    return 'Não foi possível ler $name, então nada foi entregue.';
  }

  @override
  String ecuStudioExportDeleted(String name) {
    return '$name foi excluído deste app.';
  }

  @override
  String ecuStudioExportDeleteFailed(String name) {
    return 'Não foi possível excluir $name. O arquivo continua no armazenamento deste app.';
  }

  @override
  String get ecuStudioExportBusy =>
      'Nada foi feito: há outra gravação, exportação ou compartilhamento em andamento. Tente de novo quando terminar.';

  @override
  String ecuStudioExportMissing(String name) {
    return '$name não está mais no armazenamento deste app.';
  }

  @override
  String get ecuStudioRigAdapter => 'Adaptador simulado (versão de teste)';

  @override
  String get ecuStudioRigCandidate => 'OpenPort simulado (rede)';

  @override
  String get ecuStudioOfflineToolsNotice =>
      'A ligação ao adaptador requer um telemóvel Android com suporte para o modo anfitrião USB. Pode usar a área de trabalho de ROM e o simulador sem ligação.';

  @override
  String get ecuStudioReadCurrentIdentity =>
      'Leia a identificação da ECU para esta ligação no ecrã principal.';

  @override
  String get ecuStudioSimApplyRecipe =>
      'Aplicar o procedimento de recuperação simulado';

  @override
  String get ecuStudioSimRecipeApplied =>
      'O procedimento simulado restaurou o conteúdo original do modelo e o modo normal.';

  @override
  String get ecuStudioSimModelUnavailable =>
      'O estado guardado do modelo interrompido está indisponível. O resultado continua desconhecido.';

  @override
  String get ecuStudioSimRecipeFailed =>
      'O procedimento simulado não foi concluído. A recuperação continua a ser necessária.';

  @override
  String get ecuStudioLoggerRigFiles =>
      'Os ficheiros cujo nome começa por ssm-log-simulated-rig-network- contêm dados do simulador de rede da versão de bancada.';

  @override
  String get ecuStudioSimOperationBackup => 'Cópia de segurança simulada';

  @override
  String get ecuStudioSimOperationProgram => 'Programação simulada';

  @override
  String get ecuStudioSimRequirementsTrusted =>
      'Os requisitos correspondem a um resumo verificado';

  @override
  String get ecuStudioSimStableContext =>
      'A ligação e a aplicação permaneceram ativas durante a verificação';

  @override
  String get ecuStudioSimRecoverJournal =>
      'Recuperar o registo de simulação perdido';

  @override
  String get ecuStudioSimRecoveryResolved => 'Recuperação simulada registada';

  @override
  String get ecuStudioHubTemporarilyRefused =>
      'A leitura da identificação foi recusada temporariamente porque a resposta a uma requisição anterior ainda pode chegar. Tente novamente em instantes.';

  @override
  String get ecuStudioLoggerStopEcuChangedDuringRun =>
      'Durante o registro, a ECU respondeu a uma verificação com outro ID de ECU ou com outros parâmetros suportados. O registro parou e nada mais foi lido. Conecte-se à ECU novamente.';

  @override
  String get ecuStudioHubSupportUnknown =>
      'O veículo não informou quais campos de identificação suporta, então esta identificação está incompleta.';

  @override
  String get ecuStudioHubFieldNotRequested => 'Não solicitado';

  @override
  String get ecuStudioHubFieldNotRead =>
      'Não lido: a leitura parou antes deste campo';

  @override
  String get ecuStudioHubUncertainReply =>
      'Algumas respostas durante a leitura da identificação não puderam ser associadas à solicitação que as gerou, então esta identificação está incompleta e nenhum VIN foi confirmado. Aguarde alguns segundos antes de ler novamente.';

  @override
  String get ecuStudioSimStopReasonPreflightBlocked =>
      'Uma das verificações prévias impediu o início da simulação.';

  @override
  String get ecuStudioSimStopReasonConsentDenied =>
      'O consentimento para esta simulação foi recusado.';

  @override
  String get ecuStudioSimStopReasonCancelledByOperator =>
      'A simulação foi cancelada.';

  @override
  String get ecuStudioSimStopReasonAuthorizationInvalid =>
      'O consentimento para esta simulação já não é válido.';

  @override
  String get ecuStudioSimStopReasonConnectionGenerationChanged =>
      'A ligação simulada mudou após a verificação prévia.';

  @override
  String get ecuStudioSimStopReasonLifecycleEpochChanged =>
      'O estado da aplicação mudou após a verificação prévia da simulação.';

  @override
  String get ecuStudioSimStopReasonLinkOwnershipLost =>
      'O simulador perdeu o acesso exclusivo à ligação.';

  @override
  String get ecuStudioSimStopReasonSupplyStale =>
      'A leitura da tensão simulada já não está atualizada.';

  @override
  String get ecuStudioSimStopReasonSupplyOutOfRange =>
      'A tensão medida na simulação estava fora do intervalo permitido.';

  @override
  String get ecuStudioSimStopReasonSupplyNotMeasured =>
      'O simulador não dispõe de uma medição de tensão utilizável.';

  @override
  String get ecuStudioSimStopReasonStationaryObservationStale =>
      'O simulador não consegue confirmar que o veículo simulado esteja parado neste momento.';

  @override
  String get ecuStudioSimStopReasonIdentityChanged =>
      'A identificação da ECU simulada já não corresponde à da verificação prévia.';

  @override
  String get ecuStudioSimStopReasonIdentityNotObserved =>
      'O simulador não conseguiu ler a identificação da ECU simulada.';

  @override
  String get ecuStudioSimStopReasonReadFailed =>
      'O simulador não conseguiu ler o bloco de memória solicitado.';

  @override
  String get ecuStudioSimStopReasonBackupMismatch =>
      'Os dados lidos da memória simulada não correspondiam à cópia de segurança.';

  @override
  String get ecuStudioSimStopReasonBackupNotRepeatable =>
      'O simulador não conseguiu confirmar que as duas leituras para a cópia de segurança eram idênticas.';

  @override
  String get ecuStudioSimStopReasonBackupIncomplete =>
      'O simulador não conseguiu ler todos os dados necessários para verificar a cópia de segurança.';

  @override
  String get ecuStudioSimStopReasonDispatchNotSent =>
      'O simulador não enviou o último pedido.';

  @override
  String get ecuStudioSimStopReasonDispatchUncertain =>
      'O simulador não consegue determinar se o último pedido teve efeito.';

  @override
  String get ecuStudioSimStopReasonDispatchRefusedByEcu =>
      'A ECU simulada recusou o último pedido.';

  @override
  String get ecuStudioSimStopReasonVerifyMismatch =>
      'A verificação indicou uma diferença em relação à imagem simulada.';

  @override
  String get ecuStudioSimStopReasonVerifyNotObserved =>
      'O simulador não recebeu um resultado de verificação utilizável.';

  @override
  String get ecuStudioSimStopReasonPostObservationFailed =>
      'O simulador não conseguiu confirmar o estado final do modelo.';

  @override
  String get ecuStudioSimStopReasonPostIdentityMismatch =>
      'A verificação final não conseguiu confirmar que a identificação, o modo e a calibração da ECU simulada correspondiam ao esperado.';

  @override
  String get ecuStudioSimStopReasonJournalFailure =>
      'O simulador não conseguiu guardar o registo da sessão.';

  @override
  String get ecuStudioSimStopReasonRestoredFromJournal =>
      'Após o reinício, a sessão simulada permite apenas a observação.';

  @override
  String get ecuStudioSimStopReasonObservedAfterInterruption =>
      'O simulador tentou observar o modelo após a interrupção.';

  @override
  String ecuStudioSimStopNextPreflight(String reason) {
    return '$reason Repita a verificação prévia.';
  }

  @override
  String ecuStudioSimStopNextObserve(String reason) {
    return '$reason Observe a ECU simulada para verificar o seu estado atual.';
  }

  @override
  String ecuStudioSimStopNextReview(String reason) {
    return '$reason Consulte o resultado e o registo da simulação para obter informações sobre a recuperação.';
  }

  @override
  String get ecuStudioSimVehicleStationarityUnconfirmed =>
      'O simulador não consegue confirmar que o veículo simulado esteja parado neste momento.';

  @override
  String get ecuStudioSimArchiveHistory =>
      'Arquivar o histórico da simulação e recomeçar';

  @override
  String get ecuStudioSimArchiveConfirmation =>
      'Deixar esta sessão simulada por resolver? O simulador guardará o histórico e qualquer ponto de controlo guardado num arquivo datado neste dispositivo e iniciará um novo registo.';

  @override
  String get ecuStudioSimArchiveFailed =>
      'Não foi possível confirmar o arquivo. Reinicie o simulador a partir do registo para verificar o histórico guardado.';

  @override
  String get ecuStudioRomHashCopyFailed => 'Não foi possível copiar o hash.';

  @override
  String ecuStudioExportCopyRefused(String name) {
    return 'Nenhuma cópia de $name foi salva: o local escolhido não aceitou o arquivo.';
  }

  @override
  String ecuStudioExportCopyExists(String name) {
    return 'Nenhuma cópia de $name foi salva: o documento escolhido já contém dados, e este app nunca sobrescreve um documento. Salve de novo e escolha um nome novo.';
  }

  @override
  String get ecuStudioExportSaveCopyUnavailable =>
      'Nesta versão não é possível salvar uma cópia fora do app neste computador. Os arquivos ficam no armazenamento do app até você excluí-los.';

  @override
  String get ecuStudioRomPickIncomplete =>
      'O sistema não conseguiu entregar todos os arquivos escolhidos, então nenhum deles foi usado.';

  @override
  String get ecuStudioRomLengthMismatch =>
      'Os bytes lidos não correspondem ao tamanho que o sistema informou para o arquivo. O arquivo não foi usado.';

  @override
  String get ecuStudioRomSaveFailedStale =>
      'Nada foi gravado: as edições mudaram depois que o resumo foi mostrado. Revise as alterações e exporte de novo.';

  @override
  String ecuStudioRomChangesSummaryAtLeast(int cells, int tables, int bytes) {
    return 'Células alteradas: pelo menos $cells (a lista para aí), em $tables tabelas. Bytes que diferem do arquivo aberto: $bytes.';
  }

  @override
  String ecuStudioRomExportChangedAtLeast(int cells, int bytes) {
    return 'O que mudou: pelo menos $cells células de tabela (a lista para aí); $bytes bytes diferem do arquivo aberto.';
  }

  @override
  String ecuStudioRomGridWindow(
    int rowFirst,
    int rowLast,
    int rows,
    int columnFirst,
    int columnLast,
    int columns,
  ) {
    return 'Linhas $rowFirst a $rowLast de $rows, colunas $columnFirst a $columnLast de $columns.';
  }

  @override
  String get ecuStudioRomGridPreviousRows => 'Linhas anteriores';

  @override
  String get ecuStudioRomGridNextRows => 'Próximas linhas';

  @override
  String get ecuStudioRomGridPreviousColumns => 'Colunas anteriores';

  @override
  String get ecuStudioRomGridNextColumns => 'Próximas colunas';

  @override
  String ecuStudioExportCopyHandedOver(String name) {
    return '$name foi entregue ao local escolhido. Este app não consegue relê-lo lá, e uma pasta na nuvem talvez ainda o esteja enviando.';
  }

  @override
  String ecuStudioExportCopyReadBack(String name) {
    return '$name foi gravado no local escolhido e relido sem alterações. Uma pasta na nuvem talvez ainda o esteja enviando.';
  }

  @override
  String ecuStudioExportCopyLeftBehind(String name) {
    return 'Nenhuma cópia de $name foi salva. O documento escolhido pode continuar nesse local, vazio ou com uma cópia incompleta.';
  }

  @override
  String ecuStudioExportDamaged(String name) {
    return '$name não corresponde mais ao que sua exportação registrou, então nada foi entregue.';
  }

  @override
  String ecuStudioExportPairDeleted(String name) {
    return '$name e o outro arquivo da sua exportação foram excluídos deste app.';
  }

  @override
  String ecuStudioExportDeletePairBody(String name, String partner) {
    return '$name e $partner, os dois arquivos desta exportação, serão removidos do armazenamento deste app. Cópias salvas em outros lugares não são afetadas. Isso não pode ser desfeito.';
  }

  @override
  String get ecuStudioExportFilesWithheld =>
      'Alguns itens desta pasta não são listados: não fazem parte de uma exportação completa que este app conseguiu verificar. Eles ficam como estão.';

  @override
  String get ecuStudioExportSaveCopyInDocuments =>
      '\"Salvar uma cópia\" não está disponível neste computador: suas exportações já estão na pasta Documentos, em ecu_studio. Copie-as de lá.';

  @override
  String get ecuStudioRomSaveFailedWithdrawn =>
      'Nada foi mantido: o ECU Studio foi desativado enquanto a exportação era gravada.';

  @override
  String get ecuStudioSimJournalFolderMissing =>
      'A pasta do registro de simulação está ausente. Restaure a pasta e reinicie a partir do registro.';

  @override
  String get ecuStudioSimJournalFileMissing =>
      'O arquivo de registro da simulação está ausente. É necessário recuperar o registro.';

  @override
  String get ecuStudioSimJournalReadFailed =>
      'Não foi possível ler o registro da simulação. Verifique o armazenamento e reinicie a partir do registro.';

  @override
  String get ecuStudioSimCounterScope =>
      'Contagens do modelo desde o início ou a redefinição do simulador';

  @override
  String ecuStudioSimBackendAttempts(int count) {
    return 'Tentativas do backend simulado: $count';
  }

  @override
  String ecuStudioSimBackendMutatingAttempts(int count) {
    return 'Tentativas de alteração de estado pelo backend simulado: $count';
  }

  @override
  String ecuStudioSimSessionMutatingCalls(int count) {
    return 'Chamadas de alteração de estado da sessão simulada: $count';
  }

  @override
  String get ecuStudioAccessTitle => 'ECU Studio em fase experimental';

  @override
  String get ecuStudioAccessConsent =>
      'O ECU Studio é experimental. Ainda não foi verificado com um adaptador ou uma ECU físicos. O acesso ao veículo é somente leitura. O aplicativo não permite programar a ECU.';

  @override
  String get ecuStudioAccessEnable => 'Ativar acesso somente leitura';

  @override
  String get ecuStudioAccessSaveFailed =>
      'Não foi possível salvar a configuração. Confira após reiniciar o aplicativo.';

  @override
  String get ecuStudioAccessOpen => 'Abrir o ECU Studio';

  @override
  String get ecuStudioAccessDisabled =>
      'O ECU Studio está desativado. Ative-o na seção experimental das configurações.';

  @override
  String get ecuStudioHubNotice =>
      'Use apenas com o veículo estacionado. Este recurso experimental só lê dados do veículo. A programação da ECU está indisponível. O ECU Studio não recebe a velocidade nem bloqueia os controles em movimento.';

  @override
  String get ecuStudioHubAdapter => 'Adaptador USB';

  @override
  String get ecuStudioHubConfig =>
      'Somente ISO 15765 com CAN de 11 bits a 500 kbit/s.';

  @override
  String get ecuStudioHubBackground =>
      'O Android pode encerrar a sessão em segundo plano. Fechar o ECU Studio libera o adaptador.';

  @override
  String get ecuStudioHubIdle => 'Nenhuma sessão com adaptador';

  @override
  String get ecuStudioHubListing => 'Procurando adaptadores USB';

  @override
  String get ecuStudioHubCandidates => 'Escolha um dispositivo conectado';

  @override
  String get ecuStudioHubEmpty =>
      'Nenhum dispositivo OpenPort encontrado. Verifique o cabo USB.';

  @override
  String get ecuStudioHubRequesting => 'Aguardando permissão USB';

  @override
  String get ecuStudioHubOpening => 'Abrindo e identificando o adaptador';

  @override
  String get ecuStudioHubIdentified => 'Adaptador identificado';

  @override
  String get ecuStudioHubOpeningChannel => 'Abrindo o canal CAN';

  @override
  String get ecuStudioHubChannelOpen => 'Canal CAN aberto';

  @override
  String get ecuStudioHubClosed => 'Sessão do adaptador encerrada';

  @override
  String get ecuStudioHubList => 'Procurar dispositivos USB';

  @override
  String ecuStudioHubSelect(String device) {
    return 'Solicitar acesso a $device';
  }

  @override
  String get ecuStudioHubOpenChannel => 'Abrir canal CAN';

  @override
  String get ecuStudioHubClose => 'Encerrar sessão';

  @override
  String ecuStudioHubFirmware(String version) {
    return 'Firmware do adaptador $version';
  }

  @override
  String get ecuStudioHubMeasure => 'Ler o pino 16 do adaptador';

  @override
  String get ecuStudioHubPinUnknown =>
      'Ainda não há leitura do pino 16 do adaptador.';

  @override
  String get ecuStudioHubNoHost =>
      'Host USB indisponível. Use um celular ou tablet Android com suporte a host USB.';

  @override
  String get ecuStudioHubDetached =>
      'O adaptador foi desconectado. Reconecte-o e procure dispositivos novamente.';

  @override
  String get ecuStudioHubChanged =>
      'O dispositivo USB mudou. Procure-o e selecione-o novamente.';

  @override
  String get ecuStudioHubWrongDevice =>
      'Dispositivo não compatível. Escolha um OpenPort 2.0.';

  @override
  String get ecuStudioHubBootloader =>
      'Modo de bootloader. Reconecte o adaptador no modo normal.';

  @override
  String get ecuStudioHubStorage =>
      'Modo de armazenamento. Remova o cartão microSD e reconecte o adaptador.';

  @override
  String get ecuStudioHubInterface =>
      'Interface de dados USB ausente. Escolha um OpenPort em modo normal.';

  @override
  String get ecuStudioHubEndpoints =>
      'Endpoints USB inesperados. Escolha um OpenPort compatível.';

  @override
  String get ecuStudioHubDenied =>
      'Permissão USB negada. Selecione o dispositivo novamente para solicitar acesso.';

  @override
  String get ecuStudioHubRevoked =>
      'A permissão USB foi revogada. Solicite acesso novamente.';

  @override
  String get ecuStudioHubGrant =>
      'O acesso USB não foi autorizado. Selecione o dispositivo para pedir permissão.';

  @override
  String get ecuStudioHubBusy =>
      'O adaptador está ocupado. Aguarde o fim da operação USB.';

  @override
  String get ecuStudioHubTimeout =>
      'A solicitação USB expirou. Verifique a conexão do adaptador.';

  @override
  String get ecuStudioHubIo =>
      'Falha na comunicação USB. Confira o cabo antes de iniciar outra sessão.';

  @override
  String get ecuStudioHubAdapterFault =>
      'O adaptador não concluiu o comando. Verifique a conexão e o modo.';

  @override
  String get ecuStudioHubUnknownWrite =>
      'Um comando pode ter sido enviado. Verifique o adaptador antes de iniciar outra sessão.';

  @override
  String get ecuStudioHubElm =>
      'Há uma sessão ELM conectada. Desconecte-a antes de usar o OpenPort.';

  @override
  String get ecuStudioHubOwner => 'A sessão foi encerrada neste dispositivo.';

  @override
  String get ecuStudioHubIdentity => 'Identificação da ECU';

  @override
  String get ecuStudioHubReadIdentity => 'Ler identificação da ECU';

  @override
  String get ecuStudioHubNotRead => 'A identificação ainda não foi lida.';

  @override
  String get ecuStudioHubReadingIdentity => 'Lendo a identificação da ECU';

  @override
  String get ecuStudioHubInterrupted =>
      'A leitura da identificação foi interrompida. Verifique a conexão do adaptador.';

  @override
  String get ecuStudioHubProfilesFailed =>
      'Não foi possível carregar os perfis incluídos. Reabra o ECU Studio para conferir.';

  @override
  String ecuStudioHubResponder(String address) {
    return 'ECU que respondeu $address';
  }

  @override
  String get ecuStudioHubVin => 'Número de identificação do veículo (VIN)';

  @override
  String get ecuStudioHubCal => 'IDs de calibração';

  @override
  String get ecuStudioHubCvns => 'Números de verificação da calibração (CVN)';

  @override
  String get ecuStudioHubName => 'Nome da ECU';

  @override
  String get ecuStudioHubShowVin => 'Mostrar VIN completo';

  @override
  String get ecuStudioHubHideVin => 'Ocultar VIN';

  @override
  String ecuStudioHubRaw(String field) {
    return 'Mostrar bytes brutos de $field';
  }

  @override
  String get ecuStudioHubOk => 'Valor recebido';

  @override
  String get ecuStudioHubAbsent => 'Nenhum valor informado';

  @override
  String get ecuStudioHubUnsupported => 'Não suportado por esta ECU';

  @override
  String get ecuStudioHubMalformed => 'Resposta malformada';

  @override
  String get ecuStudioHubNegative => 'Resposta negativa da ECU';

  @override
  String get ecuStudioHubSingle => 'Um único VIN distinto informado';

  @override
  String get ecuStudioHubConflict => 'As ECUs informaram VINs divergentes';

  @override
  String get ecuStudioHubProfile => 'Perfil da ECU';

  @override
  String get ecuStudioHubProfileUnknown => 'Perfil desconhecido';

  @override
  String get ecuStudioHubCandidate =>
      'Perfil candidato. Ainda falta confirmar:';

  @override
  String get ecuStudioHubAmbiguous => 'Vários perfis correspondem';

  @override
  String get ecuStudioHubExact => 'Correspondência exata do perfil';

  @override
  String get ecuStudioHubHardware => 'Número da peça de hardware';

  @override
  String get ecuStudioHubMarket => 'Mercado do veículo';

  @override
  String get ecuStudioHubYear => 'Ano-modelo do veículo';

  @override
  String get ecuStudioHubTransmission => 'Tipo de transmissão';

  @override
  String ecuStudioHubEvidence(int confirmed, int inferred, int unverified) {
    return 'Evidências: $confirmed confirmadas, $inferred inferidas e $unverified não verificadas.';
  }

  @override
  String get ecuStudioHubSynthetic => 'Perfil de ECU simulada';

  @override
  String get ecuStudioHubOperations => 'Elegibilidade das operações';

  @override
  String get ecuStudioHubAllowed => 'Permitido pelas regras do perfil';

  @override
  String get ecuStudioHubBlocked => 'Bloqueado pelas regras do perfil';

  @override
  String get ecuStudioHubGenericRead => 'Leituras OBD genéricas';

  @override
  String get ecuStudioHubEnhanced => 'Registro avançado';

  @override
  String get ecuStudioHubBackup => 'Backup da memória flash da ECU';

  @override
  String get ecuStudioHubEdit => 'Edição de ROM offline';

  @override
  String get ecuStudioHubBench => 'Programação da ECU em bancada';

  @override
  String get ecuStudioHubLive => 'Programação da ECU no veículo';

  @override
  String get ecuStudioHubNeedIdentity =>
      'É necessária a identificação de um veículo conectado.';

  @override
  String get ecuStudioHubNotLive =>
      'A identificação não veio de um veículo conectado.';

  @override
  String get ecuStudioHubNeedProfile =>
      'Nenhum perfil de ECU foi identificado.';

  @override
  String get ecuStudioHubNeedExact => 'O perfil é apenas um candidato.';

  @override
  String get ecuStudioHubRevokedProfile => 'O perfil foi retirado.';

  @override
  String get ecuStudioHubNotGranted => 'O perfil não autoriza esta operação.';

  @override
  String get ecuStudioHubLowTier =>
      'As evidências não atingem o nível de qualificação exigido.';

  @override
  String get ecuStudioHubFixtureOnly =>
      'Perfis simulados não habilitam operações no veículo.';

  @override
  String get ecuStudioHubTools => 'Ferramentas do estúdio';

  @override
  String get ecuStudioHubRomTool => 'Área de ROM offline';

  @override
  String get ecuStudioHubLoggerTool => 'Registrador de diagnóstico';

  @override
  String get ecuStudioHubSimTool => 'ECU simulada, sem tráfego no adaptador';

  @override
  String get ecuStudioHubIdentifyFailed =>
      'O adaptador não se identificou. Reconecte-o no modo normal.';

  @override
  String get ecuStudioHubDemo => 'Identificação de demonstração (simulada)';

  @override
  String get ecuStudioHubReplay => 'Identificação de uma reprodução';

  @override
  String get ecuStudioHubImported => 'Identificação importada';

  @override
  String get ecuStudioHubOtherIdentity =>
      'A correspondência do perfil pertence a outra identificação.';

  @override
  String get ecuStudioHubOldProfile =>
      'Esta revisão do perfil não está mais vigente.';

  @override
  String get ecuStudioHubMissingCal =>
      'A ECU esperada não informou um ID de calibração correspondente.';

  @override
  String get ecuStudioHubNone =>
      'Nenhuma ECU identificada informou um VIN válido';

  @override
  String ecuStudioHubReading(int mv, String date, String time) {
    return 'O pino 16 do adaptador mediu $mv mV em $date às $time.';
  }

  @override
  String ecuStudioHubObservedAge(int seconds) {
    return 'Medido há $seconds s';
  }

  @override
  String get ecuStudioHubNoRaw => 'Nenhum byte bruto foi retido.';

  @override
  String get ecuStudioHubPermissionPrompt =>
      'Há uma solicitação USB pendente. Responda ao pedido de permissão do Android.';

  @override
  String get ecuStudioHubPermissionFailed =>
      'O Android não conseguiu solicitar acesso USB. Selecione o dispositivo novamente.';

  @override
  String get ecuStudioHubAlreadyOpen =>
      'O adaptador já está aberto. Encerre a sessão atual.';

  @override
  String get ecuStudioHubReleasing =>
      'A sessão anterior está liberando a interface USB. Aguarde a conclusão.';

  @override
  String get ecuStudioHubEvents =>
      'Os eventos USB estão indisponíveis. Reabra o ECU Studio.';

  @override
  String get ecuStudioHubOpenFailed =>
      'Não foi possível abrir o dispositivo USB. Reconecte-o.';

  @override
  String get ecuStudioHubClaimFailed =>
      'Não foi possível reservar a interface USB. Feche os aplicativos que usam o adaptador.';

  @override
  String get ecuStudioHubCancelled =>
      'A abertura do dispositivo USB foi cancelada. Selecione-o novamente.';

  @override
  String get ecuStudioHubPlatform =>
      'O serviço USB do Android falhou. Reinicie o aplicativo.';

  @override
  String get ecuStudioHubUsbReply =>
      'O serviço USB retornou uma resposta ilegível. Reinicie o aplicativo.';

  @override
  String get ecuStudioHubNotSent =>
      'O comando USB não foi enviado. Verifique a conexão do adaptador.';

  @override
  String get ecuStudioHubRejected =>
      'O adaptador recusou o comando. Verifique o modo de operação.';

  @override
  String get ecuStudioHubAdapterReply =>
      'O adaptador retornou uma resposta inesperada. Verifique o modo de operação.';

  @override
  String get ecuStudioHubSyncLost =>
      'O fluxo de dados do adaptador perdeu a sincronização. Reconecte o adaptador.';

  @override
  String get ecuStudioHubStageChanged =>
      'O comando não se aplica a esta etapa da sessão. Inicie uma nova sessão.';

  @override
  String get ecuStudioHubProfileNotTrusted =>
      'Esta versão do perfil não foi aprovada para uso em um veículo.';

  @override
  String get ecuStudioRomTitle => 'Área de trabalho de ROM';

  @override
  String get ecuStudioRomIntro =>
      'Tudo nesta tela trabalha com arquivos deste dispositivo. Nada é enviado a um veículo, a um adaptador ou à rede.';

  @override
  String get ecuStudioRomFileSection => 'Arquivo ROM';

  @override
  String get ecuStudioRomFileEmptyTitle => 'Nenhum arquivo ROM aberto';

  @override
  String get ecuStudioRomFileEmptyBody =>
      'Abra um arquivo ROM que seja seu para ver as tabelas. O arquivo é lido para a memória e não é enviado. No Android, escolher um arquivo cria uma cópia temporária no cache deste app; o app exclui essa cópia assim que termina de usar o arquivo.';

  @override
  String get ecuStudioRomOpenFile => 'Abrir arquivo ROM';

  @override
  String get ecuStudioRomOpenAnotherFile => 'Abrir outro arquivo ROM';

  @override
  String get ecuStudioRomFileNameLabel => 'Nome do arquivo';

  @override
  String get ecuStudioRomFileLengthLabel => 'Tamanho em bytes';

  @override
  String get ecuStudioRomHashLabel => 'Hash do conteúdo (SHA-256)';

  @override
  String get ecuStudioRomCopyHash => 'Copiar o hash completo';

  @override
  String get ecuStudioRomHashCopied => 'Hash copiado.';

  @override
  String get ecuStudioRomProvenanceImported =>
      'Arquivo importado. Não se sabe quais dos seus bytes foram realmente lidos de uma ECU.';

  @override
  String ecuStudioRomProvenanceManifest(int read, int total) {
    return 'O manifesto declara que $read de $total bytes foram lidos de uma ECU. Este app não consegue conferir essa declaração.';
  }

  @override
  String get ecuStudioRomOriginDesktopImport =>
      'Origem registrada no manifesto: importado de uma ferramenta de desktop.';

  @override
  String get ecuStudioRomOriginEcuReadback =>
      'Origem registrada no manifesto: lido de uma ECU.';

  @override
  String get ecuStudioRomOriginSynthetic =>
      'Origem registrada no manifesto: dados de teste sintéticos, não vindos de um veículo.';

  @override
  String get ecuStudioRomOriginEditedExport =>
      'Origem registrada no manifesto: exportação editada de outra imagem.';

  @override
  String get ecuStudioRomOpenManifest => 'Abrir manifesto de backup';

  @override
  String get ecuStudioRomRemoveManifest => 'Remover manifesto';

  @override
  String get ecuStudioRomManifestFileLabel => 'Arquivo de manifesto';

  @override
  String get ecuStudioRomManifestNone =>
      'Nenhum manifesto aberto para este arquivo.';

  @override
  String get ecuStudioRomManifestValidated =>
      'O manifesto corresponde a este arquivo: mesmo tamanho, mesmo hash, e os bytes de preenchimento declarados estão presentes.';

  @override
  String get ecuStudioRomManifestLengthMismatch =>
      'O manifesto descreve um arquivo de tamanho diferente deste.';

  @override
  String get ecuStudioRomManifestShaMismatch =>
      'O manifesto descreve outro conteúdo: o hash dele difere do deste arquivo.';

  @override
  String get ecuStudioRomManifestFillMismatch =>
      'O manifesto declara uma região de preenchimento que este arquivo não contém.';

  @override
  String get ecuStudioRomImageEmpty => 'O arquivo está vazio.';

  @override
  String get ecuStudioRomImageOversize =>
      'O arquivo é maior que os 8 MiB aceitos por esta área de trabalho.';

  @override
  String get ecuStudioRomImageNonByte =>
      'O conteúdo do arquivo não é uma sequência de bytes.';

  @override
  String get ecuStudioRomPickerFailed =>
      'Não foi possível abrir o seletor de arquivos.';

  @override
  String get ecuStudioRomReadFailed => 'Não foi possível ler o arquivo.';

  @override
  String get ecuStudioRomDuplicateFileName =>
      'Dois dos arquivos têm o mesmo nome. Renomeie um deles e importe novamente.';

  @override
  String get ecuStudioRomManifestTooLarge =>
      'O manifesto é maior do que este app aceita.';

  @override
  String get ecuStudioRomManifestNotJson =>
      'Este não é um manifesto escrito por este app: o arquivo não é um objeto JSON.';

  @override
  String get ecuStudioRomManifestUnknownKey =>
      'O manifesto contém um campo que este app não conhece.';

  @override
  String get ecuStudioRomManifestMissingKey =>
      'Falta um campo obrigatório no manifesto.';

  @override
  String get ecuStudioRomManifestWrongType =>
      'Um campo do manifesto tem o tipo errado.';

  @override
  String get ecuStudioRomManifestSchemaVersion =>
      'O manifesto usa uma versão de esquema que este app não suporta.';

  @override
  String get ecuStudioRomManifestUnknownValue =>
      'Um campo do manifesto contém um valor que este app não conhece.';

  @override
  String get ecuStudioRomManifestInvalidValue =>
      'Um campo do manifesto contém um valor inválido.';

  @override
  String get ecuStudioRomManifestCoverage =>
      'A lista de cobertura do manifesto não descreve cada byte do arquivo exatamente uma vez.';

  @override
  String get ecuStudioRomManifestContradiction =>
      'Campos do manifesto se contradizem.';

  @override
  String ecuStudioRomDetailCode(String code) {
    return 'Código do motivo: $code';
  }

  @override
  String ecuStudioRomDetailField(String field) {
    return 'Campo afetado: $field';
  }

  @override
  String ecuStudioRomDetailFile(String file) {
    return 'Arquivo afetado: $file';
  }

  @override
  String ecuStudioRomDetailSubject(String subject) {
    return 'Indicado pela recusa: $subject';
  }

  @override
  String get ecuStudioRomProfileSection => 'Perfil da ECU';

  @override
  String get ecuStudioRomProfileIntro =>
      'Escolha a ECU a que este arquivo se destina. A escolha é uma declaração sua; o app não a detecta pelo arquivo nem pelo nome dele.';

  @override
  String get ecuStudioRomChooseProfile => 'Escolher perfil da ECU';

  @override
  String get ecuStudioRomProfilePickerTitle => 'Para qual ECU é este arquivo?';

  @override
  String get ecuStudioRomProfileNoneOption => 'Sem perfil';

  @override
  String ecuStudioRomProfileStatement(String id, int revision) {
    return 'Sua declaração: este arquivo é para o perfil $id, revisão $revision.';
  }

  @override
  String ecuStudioRomProfileRowDetail(String mcu, int size) {
    return 'Microcontrolador $mcu, tamanho da ROM $size bytes';
  }

  @override
  String get ecuStudioRomProfilesLoading =>
      'Carregando os perfis de ECU incluídos';

  @override
  String get ecuStudioRomProfilesEmpty =>
      'Esta versão não inclui nenhum perfil de ECU, então as tabelas ficam somente para visualização.';

  @override
  String get ecuStudioRomProfilesError =>
      'Não foi possível carregar os perfis de ECU incluídos, então nenhum pode ser escolhido.';

  @override
  String get ecuStudioRomProfileSynthetic =>
      'Perfil sintético para testes. Não descreve nenhuma ECU real.';

  @override
  String ecuStudioRomProfileSizes(int expected, int actual) {
    return 'Tamanho da ROM no perfil: $expected bytes. Tamanho deste arquivo: $actual bytes.';
  }

  @override
  String get ecuStudioRomProfileCompatNone =>
      'Nenhum perfil foi escolhido, então as tabelas ficam somente para visualização.';

  @override
  String get ecuStudioRomProfileCompatMatch =>
      'O tamanho do arquivo é igual ao tamanho da ROM do perfil. Nada mais no arquivo foi conferido com o perfil.';

  @override
  String get ecuStudioRomProfileCompatMismatch =>
      'O tamanho do arquivo difere do tamanho da ROM do perfil, então as tabelas ficam somente para visualização.';

  @override
  String get ecuStudioRomTierSynthetic =>
      'Evidência deste perfil: um modelo sintético, sem nenhuma ECU real por trás.';

  @override
  String get ecuStudioRomTierNeedsSource =>
      'Evidência deste perfil: ainda sem fonte revisada.';

  @override
  String get ecuStudioRomTierNeedsBench =>
      'Evidência deste perfil: uma fonte foi revisada; nada foi conferido em bancada.';

  @override
  String get ecuStudioRomTierBench =>
      'Evidência deste perfil: conferido em bancada, não em um veículo.';

  @override
  String get ecuStudioRomTierVehicle =>
      'Evidência deste perfil: conferido em um veículo.';

  @override
  String get ecuStudioRomEditBlockRevoked =>
      'Este perfil foi revogado, então a edição está desativada.';

  @override
  String get ecuStudioRomEditBlockNotCurrent =>
      'Este perfil não é uma revisão vigente do conjunto incluído, então a edição está desativada.';

  @override
  String get ecuStudioRomEditBlockNotGranted =>
      'Este perfil não concede a edição offline, então a edição está desativada.';

  @override
  String get ecuStudioRomEditBlockOther =>
      'Uma regra deste perfil bloqueia a edição por um motivo que esta tela não lista, então a edição está desativada.';

  @override
  String get ecuStudioRomDefinitionSection => 'Arquivos de definição';

  @override
  String get ecuStudioRomDefinitionIntro =>
      'Importe os arquivos XML de definição desta ROM (formato RomRaider ou EcuFlash). Uma definição pode precisar de vários arquivos.';

  @override
  String get ecuStudioRomImportDefinitions => 'Importar arquivos de definição';

  @override
  String get ecuStudioRomClearDefinitions =>
      'Remover todos os arquivos de definição';

  @override
  String get ecuStudioRomDefinitionNone =>
      'Nenhum arquivo de definição importado.';

  @override
  String ecuStudioRomDefinitionIdsFound(int count) {
    return 'Definições encontradas nos arquivos: $count';
  }

  @override
  String get ecuStudioRomDefinitionChoose =>
      'Foram encontradas várias definições. Escolha a deste arquivo; o app não escolhe por você.';

  @override
  String get ecuStudioRomChooseDefinition => 'Escolher definição';

  @override
  String get ecuStudioRomSearchDefinitions => 'Pesquisar definições por ID';

  @override
  String get ecuStudioRomNoDefinitionMatches =>
      'Nenhum ID de definição corresponde à pesquisa.';

  @override
  String ecuStudioRomDefinitionChosen(String id) {
    return 'Definição escolhida: $id';
  }

  @override
  String ecuStudioRomDefinitionChain(String chain) {
    return 'Herda nesta ordem, a base primeiro: $chain';
  }

  @override
  String get ecuStudioRomWorking => 'Processando os arquivos';

  @override
  String get ecuStudioRomDefCompatNone =>
      'Nenhuma definição foi escolhida, então nenhuma tabela pode ser listada.';

  @override
  String get ecuStudioRomDefCompatMatch =>
      'A definição corresponde a este arquivo: o tamanho e o ID interno conferem.';

  @override
  String get ecuStudioRomDefCompatSize =>
      'Tamanho diferente: a definição é para um arquivo de outro tamanho. As tabelas ficam somente para visualização.';

  @override
  String get ecuStudioRomDefCompatId =>
      'ID diferente: o ID interno deste arquivo difere do da definição. As tabelas ficam somente para visualização.';

  @override
  String get ecuStudioRomDefCompatNotCheckable =>
      'Não verificável: a definição não oferece como conferir que pertence a este arquivo. As tabelas ficam somente para visualização.';

  @override
  String get ecuStudioRomDefFailEmptySet =>
      'Nenhum arquivo de definição foi fornecido.';

  @override
  String ecuStudioRomDefFailTooManyFiles(int limit) {
    return 'Arquivos demais: um conjunto comporta no máximo $limit.';
  }

  @override
  String ecuStudioRomDefFailSetTooLarge(int limit) {
    return 'Os arquivos juntos ultrapassam o limite de $limit MiB.';
  }

  @override
  String ecuStudioRomDefFailFileTooLarge(int limit) {
    return 'Grande demais: um arquivo ultrapassa o limite de $limit MiB.';
  }

  @override
  String get ecuStudioRomDefFailFileEmpty =>
      'Um arquivo de definição está vazio.';

  @override
  String get ecuStudioRomDefFailFileName =>
      'Um nome de arquivo não é aceitável como nome de definição.';

  @override
  String get ecuStudioRomDefFailEncoding =>
      'A codificação de texto de um arquivo não pode ser lida.';

  @override
  String get ecuStudioRomDefFailDoctype =>
      'Um arquivo contém uma declaração DOCTYPE que este app não aceita: ela está malformada ou declara mais do que elementos e listas de atributos. Uma linha DOCTYPE simples é aceita.';

  @override
  String get ecuStudioRomDefFailEntity =>
      'Um arquivo declara ou usa entidades XML diferentes das padrão. Esses arquivos são recusados.';

  @override
  String get ecuStudioRomDefFailMalformedXml =>
      'Um arquivo não é XML bem formado.';

  @override
  String get ecuStudioRomDefFailXmlLimit =>
      'Um arquivo ultrapassa um limite do leitor de XML.';

  @override
  String get ecuStudioRomDefFailUnexpectedRoot =>
      'Um arquivo não é uma definição do RomRaider nem do EcuFlash.';

  @override
  String get ecuStudioRomDefFailMixedFormat =>
      'Uma cadeia de herança mistura definições do RomRaider e do EcuFlash.';

  @override
  String get ecuStudioRomDefFailMissingId => 'Uma definição não tem ID.';

  @override
  String get ecuStudioRomDefFailDuplicateId =>
      'Duas definições compartilham o mesmo ID.';

  @override
  String get ecuStudioRomDefFailBadValue =>
      'Uma definição contém um número ou uma ordem de bytes que não pode ser lida.';

  @override
  String get ecuStudioRomDefFailDuplicateName =>
      'Uma definição nomeia duas vezes a mesma escala ou a mesma base.';

  @override
  String get ecuStudioRomDefFailPathReference =>
      'Uma definição se refere a outro arquivo por um caminho. Só nomes simples são aceitos.';

  @override
  String get ecuStudioRomDefFailMissingBase =>
      'Base ausente: uma definição herda de outra que não está nos arquivos importados. Importe o arquivo que a contém.';

  @override
  String get ecuStudioRomDefFailCycle =>
      'Ciclo de herança: as definições herdam umas das outras em círculo.';

  @override
  String get ecuStudioRomDefFailTooDeep =>
      'A cadeia de herança tem mais de 8 níveis.';

  @override
  String get ecuStudioRomDefFailUnknownDefinition =>
      'A definição escolhida não está nos arquivos importados.';

  @override
  String get ecuStudioRomTablesSection => 'Tabelas de calibração';

  @override
  String get ecuStudioRomTablesNeedDefinition =>
      'Escolha uma definição para listar as tabelas deste arquivo.';

  @override
  String ecuStudioRomCountEditable(int count) {
    return 'Podem ser editadas: $count';
  }

  @override
  String ecuStudioRomCountViewOnly(int count) {
    return 'Somente visualização: $count';
  }

  @override
  String ecuStudioRomCountUnavailable(int count) {
    return 'Não podem ser mostradas: $count';
  }

  @override
  String get ecuStudioRomSearchTables => 'Buscar tabelas por nome';

  @override
  String get ecuStudioRomNoTableMatches =>
      'Nenhuma tabela corresponde à busca.';

  @override
  String get ecuStudioRomUncategorized => 'Sem categoria';

  @override
  String get ecuStudioRomOpenTable => 'Abre a tabela';

  @override
  String get ecuStudioRomTierEditable => 'Pode ser editada';

  @override
  String get ecuStudioRomTierViewOnly => 'Somente visualização';

  @override
  String get ecuStudioRomTierUnavailable => 'Não pode ser mostrada';

  @override
  String get ecuStudioRomWhyUnresolved =>
      'Falta na definição algo necessário para ler esta tabela (endereço, tipo de armazenamento, tamanho ou ordem dos bytes).';

  @override
  String get ecuStudioRomWhyUnsupported =>
      'A definição usa nesta tabela um recurso que este app não decodifica.';

  @override
  String get ecuStudioRomWhyInvalid =>
      'A definição desta tabela se contradiz ou não pode ser lida.';

  @override
  String get ecuStudioRomWhyOutsideImage =>
      'A tabela ou um de seus eixos fica fora deste arquivo.';

  @override
  String get ecuStudioRomWhyDefSize =>
      'A definição é para um arquivo de outro tamanho.';

  @override
  String get ecuStudioRomWhyDefId =>
      'O ID interno deste arquivo difere do da definição.';

  @override
  String get ecuStudioRomWhyDefNotCheckable =>
      'Não é possível conferir que a definição pertence a este arquivo.';

  @override
  String get ecuStudioRomWhyNoInverse =>
      'A definição não traz fórmula para converter um valor de volta em dados armazenados.';

  @override
  String get ecuStudioRomWhyInverseInvalid =>
      'A fórmula inversa da definição não pode ser lida.';

  @override
  String get ecuStudioRomWhyInverseInconsistent =>
      'A fórmula inversa da definição não desfaz a fórmula direta.';

  @override
  String get ecuStudioRomWhyNothingToEdit =>
      'Esta entrada contém rótulos fixos, não valores armazenados no arquivo.';

  @override
  String get ecuStudioRomWhyNoProfile => 'Nenhum perfil de ECU foi escolhido.';

  @override
  String get ecuStudioRomWhyProfileGeometry =>
      'O tamanho do arquivo difere do tamanho da ROM do perfil escolhido.';

  @override
  String get ecuStudioRomWhyProtected =>
      'A tabela toca uma região que o perfil marca como protegida.';

  @override
  String get ecuStudioRomWhyUnreadable =>
      'A tabela toca uma região que, segundo o perfil, não pode ser lida por OBD.';

  @override
  String get ecuStudioRomWhyChecksumRegion =>
      'A tabela toca a região que o perfil reserva para a tabela de checksums.';

  @override
  String get ecuStudioRomWhyChecksumTable =>
      'A tabela se sobrepõe à própria tabela de checksums.';

  @override
  String get ecuStudioRomWhyInternalId =>
      'A tabela cobre os bytes pelos quais a definição identifica este arquivo.';

  @override
  String get ecuStudioRomWhyManifestMismatch =>
      'O manifesto aberto não descreve este arquivo. Abra o manifesto correto ou remova este.';

  @override
  String get ecuStudioRomWhyCoverageFill =>
      'O manifesto diz que estes bytes são preenchimento, não conteúdo lido de uma ECU.';

  @override
  String get ecuStudioRomWhyCoverageNotRead =>
      'O manifesto diz que estes bytes não foram lidos da ECU.';

  @override
  String ecuStudioRomTableSize(int columns, int rows) {
    return '$columns colunas por $rows linhas';
  }

  @override
  String ecuStudioRomTableUnits(String units) {
    return 'Valores em $units';
  }

  @override
  String get ecuStudioRomUnitNotStated => 'unidade não indicada';

  @override
  String ecuStudioRomAxisColumns(String name, String units) {
    return 'Eixo das colunas: $name ($units)';
  }

  @override
  String ecuStudioRomAxisRows(String name, String units) {
    return 'Eixo das linhas: $name ($units)';
  }

  @override
  String ecuStudioRomCellLabel(int row, int column) {
    return 'Linha $row, coluna $column';
  }

  @override
  String ecuStudioRomCellLabelChanged(int row, int column) {
    return 'Linha $row, coluna $column, alterada';
  }

  @override
  String get ecuStudioRomChangedMark => 'editado';

  @override
  String get ecuStudioRomNoScaledValue => 'sem valor';

  @override
  String get ecuStudioRomSelectCellHint =>
      'Selecione uma célula para ver os valores.';

  @override
  String ecuStudioRomSelectedCell(int row, int column) {
    return 'Célula selecionada: linha $row, coluna $column';
  }

  @override
  String ecuStudioRomScaledValue(String value) {
    return 'Valor em escala: $value';
  }

  @override
  String get ecuStudioRomScaledValueUnavailable =>
      'Valor em escala: não pode ser calculado pela definição';

  @override
  String ecuStudioRomRawValue(String value) {
    return 'Valor bruto armazenado: $value';
  }

  @override
  String get ecuStudioRomAdvancedToggle => 'Mostrar endereços e bytes brutos';

  @override
  String ecuStudioRomCellAddress(String address) {
    return 'Deslocamento no arquivo: $address';
  }

  @override
  String ecuStudioRomCellOriginalBytes(String bytes) {
    return 'Bytes no arquivo aberto, antes de qualquer edição: $bytes';
  }

  @override
  String get ecuStudioRomViewStatusOk =>
      'Os valores mostrados são os da cópia de trabalho, incluindo suas edições.';

  @override
  String get ecuStudioRomViewStatusUnknown =>
      'Esta tabela não está na definição escolhida.';

  @override
  String get ecuStudioRomViewStatusUnavailable =>
      'Esta tabela não pode ser mostrada, pelos motivos abaixo.';

  @override
  String ecuStudioRomEditFieldLabel(String units) {
    return 'Novo valor ($units)';
  }

  @override
  String get ecuStudioRomEditApply => 'Gravar na cópia de trabalho';

  @override
  String get ecuStudioRomEditNotANumber => 'Digite um número.';

  @override
  String ecuStudioRomEditStored(String stored, String requested) {
    return 'Armazenado após o arredondamento: $stored. Você digitou $requested.';
  }

  @override
  String get ecuStudioRomEditRejectNotEditable =>
      'Nada foi gravado: esta tabela é somente para visualização.';

  @override
  String get ecuStudioRomEditRejectCellRange =>
      'Nada foi gravado: essa célula está fora da tabela.';

  @override
  String get ecuStudioRomEditRejectNonFinite =>
      'Nada foi gravado: o valor não é um número finito.';

  @override
  String get ecuStudioRomEditRejectDeclaredRange =>
      'Nada foi gravado: o valor está fora da faixa que a definição declara para esta tabela.';

  @override
  String get ecuStudioRomEditRejectStorageRange =>
      'Nada foi gravado: o valor não cabe no tipo de armazenamento desta tabela.';

  @override
  String get ecuStudioRomEditRejectInverse =>
      'Nada foi gravado: a fórmula inversa da definição não conseguiu converter este valor.';

  @override
  String get ecuStudioRomEditRejectNoChange =>
      'Nada mudou: a célula já armazena esse valor.';

  @override
  String get ecuStudioRomEditRejectInconsistent =>
      'A edição foi descartada: ela teria alterado bytes fora desta tabela.';

  @override
  String get ecuStudioRomHistoryApplied =>
      'O histórico de edições andou um passo.';

  @override
  String get ecuStudioRomHistoryNothing =>
      'Não há passo a dar no histórico de edições.';

  @override
  String get ecuStudioRomHistoryInconsistent =>
      'O passo foi descartado: ele teria alterado bytes fora da sua tabela.';

  @override
  String get ecuStudioRomUndo => 'Desfazer a última edição';

  @override
  String get ecuStudioRomRedo => 'Refazer a edição desfeita';

  @override
  String get ecuStudioRomChangesSection => 'Suas edições';

  @override
  String get ecuStudioRomChangesTitle => 'Revisar alterações';

  @override
  String ecuStudioRomChangesSummary(int cells, int tables, int bytes) {
    return 'Células alteradas: $cells, em $tables tabelas. Bytes que diferem do arquivo aberto: $bytes.';
  }

  @override
  String get ecuStudioRomNoChanges =>
      'Sem alterações. A cópia de trabalho é igual ao arquivo aberto.';

  @override
  String get ecuStudioRomReviewChanges => 'Revisar alterações e exportar';

  @override
  String get ecuStudioRomChangedCellsHeading =>
      'Células alteradas, antes e depois';

  @override
  String ecuStudioRomCellChange(
    int row,
    int column,
    String before,
    String after,
  ) {
    return 'Linha $row, coluna $column: $before passou a $after';
  }

  @override
  String get ecuStudioRomChangedRangesHeading =>
      'Faixas de bytes que diferem do arquivo aberto';

  @override
  String ecuStudioRomByteRange(String start, String end, int count) {
    return 'De $start até $end, sem incluí-lo: $count bytes';
  }

  @override
  String ecuStudioRomListFirstOf(int shown, int total) {
    return 'Mostrando os primeiros $shown de $total.';
  }

  @override
  String get ecuStudioRomListCut =>
      'A lista foi encurtada; existem mais entradas do que as mostradas.';

  @override
  String get ecuStudioRomChecksumHeading => 'Estado dos checksums';

  @override
  String get ecuStudioRomChecksumUnknownLayout =>
      'Este app não sabe onde fica a tabela de checksums desta ROM. Os checksums não são conferidos nem atualizados.';

  @override
  String get ecuStudioRomChecksumOutOfBounds =>
      'O local indicado para a tabela de checksums fica fora deste arquivo.';

  @override
  String get ecuStudioRomChecksumReported =>
      'A tabela de checksums da cópia de trabalho foi lida.';

  @override
  String get ecuStudioRomChecksumVerdictOk =>
      'Cada entrada ativa de checksum confere com os bytes que cobre. Isso não diz nada sobre o que uma ECU aceita.';

  @override
  String get ecuStudioRomChecksumVerdictDisabled =>
      'Todas as entradas de checksum estão marcadas como desativadas.';

  @override
  String get ecuStudioRomChecksumVerdictMismatch =>
      'Pelo menos uma entrada de checksum não confere com os bytes que cobre.';

  @override
  String get ecuStudioRomChecksumVerdictUncomputable =>
      'Pelo menos uma entrada de checksum não pode ser calculada.';

  @override
  String get ecuStudioRomExport => 'Exportar para um novo arquivo';

  @override
  String get ecuStudioRomExportTitle => 'Antes de exportar';

  @override
  String ecuStudioRomExportChanged(int cells, int bytes) {
    return 'O que mudou: $cells células de tabela; $bytes bytes diferem do arquivo aberto.';
  }

  @override
  String get ecuStudioRomExportChecksumsNotUpdated =>
      'Os checksums não foram atualizados: este app não sabe onde fica a tabela de checksums desta ROM.';

  @override
  String ecuStudioRomExportChecksumsUpdated(int count) {
    return 'Entradas de checksum regravadas na exportação: $count.';
  }

  @override
  String ecuStudioRomExportHashOriginal(String hash) {
    return 'Hash do arquivo aberto: $hash';
  }

  @override
  String ecuStudioRomExportHashNew(String hash) {
    return 'Hash da exportação: $hash';
  }

  @override
  String get ecuStudioRomReviewNotEligible =>
      'Esta exportação não é elegível para a revisão de programação.';

  @override
  String get ecuStudioRomReviewEligible =>
      'Este app não encontrou nada que exclua a exportação de uma revisão de programação. O app em si não consegue programar uma ECU.';

  @override
  String get ecuStudioRomReviewReasonsHeading => 'Por que não é elegível';

  @override
  String get ecuStudioRomBlockerNoProfile =>
      'Nenhum perfil de ECU foi escolhido.';

  @override
  String get ecuStudioRomBlockerProfileGeometry =>
      'O tamanho do arquivo difere do tamanho da ROM do perfil.';

  @override
  String get ecuStudioRomBlockerNoDefinition =>
      'Nenhuma definição foi escolhida.';

  @override
  String get ecuStudioRomBlockerNoManifest =>
      'O arquivo veio sem manifesto de backup, então nada indica de onde vêm os bytes.';

  @override
  String get ecuStudioRomBlockerManifestNotValidated =>
      'O manifesto não descreve este arquivo.';

  @override
  String get ecuStudioRomBlockerNoChecksumLayout =>
      'Este app não sabe onde fica a tabela de checksums, então os checksums não foram atualizados.';

  @override
  String get ecuStudioRomBlockerChecksumEntries =>
      'Depois do recálculo, nem todas as entradas de checksum estão coerentes.';

  @override
  String get ecuStudioRomBlockerUnattributed =>
      'Alguns bytes alterados não pertencem a nenhuma tabela.';

  @override
  String get ecuStudioRomBlockerChangedNotEditable =>
      'Uma edição também alterou uma tabela que compartilha os bytes e não pode ser editada.';

  @override
  String get ecuStudioRomExportNewFileNote =>
      'A exportação é gravada como um novo arquivo com seu próprio manifesto. O arquivo aberto não é alterado.';

  @override
  String get ecuStudioRomExportConfirm => 'Gravar os novos arquivos';

  @override
  String get ecuStudioRomCancel => 'Cancelar';

  @override
  String get ecuStudioRomClose => 'Fechar';

  @override
  String get ecuStudioRomRefusedUnattributed =>
      'Nada foi exportado: a cópia de trabalho difere do arquivo aberto fora de qualquer tabela.';

  @override
  String get ecuStudioRomRefusedChecksumBounds =>
      'Nada foi exportado: o local da tabela de checksums fica fora do arquivo.';

  @override
  String get ecuStudioRomRefusedChecksumEntry =>
      'Nada foi exportado: uma entrada de checksum não pode ser recalculada.';

  @override
  String get ecuStudioRomRefusedManifest =>
      'Nada foi exportado: não foi possível montar o manifesto da exportação.';

  @override
  String get ecuStudioRomRefusedCoverage =>
      'Nada foi exportado: um checksum recalculado seria gravado em bytes que o manifesto declara como preenchimento.';

  @override
  String get ecuStudioRomSaving => 'Gravando os arquivos de exportação';

  @override
  String ecuStudioRomSaved(String image, String manifest) {
    return 'Gravado na pasta de documentos do app: $image e $manifest.';
  }

  @override
  String get ecuStudioRomSaveFailedTargetIsSource =>
      'Nada foi gravado: o destino seria o próprio arquivo aberto.';

  @override
  String get ecuStudioRomSaveFailedBusy =>
      'Nada foi gravado: há outra gravação, exportação ou compartilhamento em andamento. Tente de novo quando terminar.';

  @override
  String get ecuStudioRomSaveFailedStorage =>
      'Não foi possível gravar os arquivos de exportação. Nada foi mantido.';

  @override
  String get ecuStudioRomDiscardTitle => 'Descartar suas edições?';

  @override
  String get ecuStudioRomDiscardBody =>
      'Este passo reabre a área de trabalho. As edições não exportadas se perdem; os arquivos já exportados ficam onde estão.';

  @override
  String get ecuStudioRomDiscardConfirm => 'Descartar edições';

  @override
  String get ecuStudioRomCompare => 'Comparar com outro arquivo';

  @override
  String get ecuStudioRomCompareTitle => 'Comparar arquivos ROM';

  @override
  String get ecuStudioRomCompareNote =>
      'A comparação usa o arquivo como foi aberto, não as suas edições.';

  @override
  String get ecuStudioRomComparePick => 'Escolher o segundo arquivo';

  @override
  String get ecuStudioRomCompareSecondFile => 'Segundo arquivo';

  @override
  String get ecuStudioRomCompareIdentical =>
      'Idênticos: os dois arquivos têm os mesmos bytes.';

  @override
  String get ecuStudioRomCompareDifferent =>
      'Diferentes: os dois arquivos não têm os mesmos bytes.';

  @override
  String get ecuStudioRomCompareNotComparable =>
      'Não comparáveis: os dois arquivos não podem ser comparados byte a byte.';

  @override
  String get ecuStudioRomCompareReasonLength =>
      'Os dois arquivos têm tamanhos diferentes.';

  @override
  String get ecuStudioRomCompareReasonNothing =>
      'Não há nenhum byte para comparar.';

  @override
  String ecuStudioRomCompareCounts(int differing, int compared) {
    return 'Bytes que diferem: $differing dos $compared comparados.';
  }

  @override
  String get ecuStudioRomCompareRangesHeading => 'Primeiras faixas que diferem';

  @override
  String ecuStudioRomCompareTables(String tables) {
    return 'Tabelas que tocam esta faixa: $tables';
  }

  @override
  String get ecuStudioRomCompareNoTable =>
      'Nenhuma tabela da definição escolhida cobre esta faixa.';

  @override
  String get ecuStudioRomCompareNoDefinition =>
      'Nenhuma definição foi escolhida, então as faixas não são associadas a tabelas.';

  @override
  String get ecuStudioLoggerTitle => 'Registrador SSM (somente leitura)';

  @override
  String get ecuStudioLoggerNoticeStationary =>
      'Use somente com o veículo parado. Não opere esta tela enquanto dirige.';

  @override
  String get ecuStudioLoggerNoticeScreenOnly =>
      'O registro só funciona enquanto esta tela está aberta. Ele para quando você sai da tela ou o app vai para segundo plano.';

  @override
  String get ecuStudioLoggerNoLinkTitle =>
      'Nenhuma sessão de adaptador está aberta';

  @override
  String get ecuStudioLoggerNoLinkBody =>
      'Abra primeiro uma sessão de adaptador na página inicial do ECU Studio. Esta tela não tem dados de demonstração.';

  @override
  String get ecuStudioLoggerBackToHub =>
      'Voltar à página inicial do ECU Studio';

  @override
  String get ecuStudioLoggerOriginNotVehicle =>
      'A sessão aberta não é um veículo real. Os valores vêm de dados de demonstração ou reproduzidos.';

  @override
  String get ecuStudioLoggerDefinitionHeading => 'Definição do logger';

  @override
  String get ecuStudioLoggerDefinitionEmpty =>
      'Nenhuma definição do logger foi importada. O app não inclui nenhuma: importe um arquivo logger.xml no estilo RomRaider fornecido por você.';

  @override
  String get ecuStudioLoggerDefinitionImport =>
      'Importar uma definição do logger';

  @override
  String get ecuStudioLoggerDefinitionPickerTitle =>
      'Escolha um arquivo de definição do logger';

  @override
  String get ecuStudioLoggerDefinitionLoading => 'Lendo o arquivo…';

  @override
  String ecuStudioLoggerDefinitionFile(String name) {
    return 'Arquivo importado: $name';
  }

  @override
  String ecuStudioLoggerDefinitionSha(String hash) {
    return 'SHA-256 (primeiros 12 dígitos): $hash';
  }

  @override
  String ecuStudioLoggerDefinitionCounts(
    int parameters,
    int switches,
    int extended,
  ) {
    return 'Entradas analisadas. Parâmetros: $parameters. Interruptores: $switches. Parâmetros específicos da ECU: $extended.';
  }

  @override
  String ecuStudioLoggerDefinitionNotImported(String name, String reason) {
    return '$name não foi importado. $reason';
  }

  @override
  String get ecuStudioLoggerDefinitionPickerFailed =>
      'Não foi possível abrir ou ler o arquivo. Nada foi importado.';

  @override
  String get ecuStudioLoggerRejectTooLarge =>
      'O arquivo ultrapassa o limite de tamanho para arquivos de definição.';

  @override
  String get ecuStudioLoggerRejectEmpty => 'O arquivo está vazio.';

  @override
  String get ecuStudioLoggerRejectMalformedEncoding =>
      'O arquivo não é texto válido na codificação declarada.';

  @override
  String get ecuStudioLoggerRejectUnsupportedEncoding =>
      'O arquivo usa uma codificação de texto não compatível.';

  @override
  String get ecuStudioLoggerRejectDoctype =>
      'O arquivo contém uma declaração DOCTYPE que é recusada: ela está malformada ou declara mais do que elementos e listas de atributos. Uma linha DOCTYPE simples é aceita.';

  @override
  String get ecuStudioLoggerRejectEntity =>
      'O arquivo declara entidades XML, o que é recusado.';

  @override
  String get ecuStudioLoggerRejectXmlSyntax =>
      'O arquivo não é XML bem formado.';

  @override
  String get ecuStudioLoggerRejectStructureLimit =>
      'O arquivo ultrapassa um limite do leitor XML (número de elementos, profundidade de aninhamento, atributos por elemento, tamanho de atributo ou tamanho de texto).';

  @override
  String get ecuStudioLoggerRejectDuplicateAttribute =>
      'Um elemento do arquivo repete o mesmo atributo.';

  @override
  String get ecuStudioLoggerRejectWrongRoot =>
      'O elemento raiz não é <logger>, portanto não é uma definição do logger no estilo RomRaider.';

  @override
  String get ecuStudioLoggerRejectNoSsm =>
      'O arquivo não tem nenhum protocolo com o id SSM.';

  @override
  String get ecuStudioLoggerRejectDuplicateSsm =>
      'O arquivo tem mais de um protocolo com o id SSM.';

  @override
  String get ecuStudioLoggerRejectTooManyEntries =>
      'O arquivo lista mais entradas do que o limite permite.';

  @override
  String get ecuStudioLoggerRejectInvalidEntryId =>
      'Uma entrada do arquivo não tem id ou tem um id longo demais.';

  @override
  String get ecuStudioLoggerRejectDuplicateEntryId =>
      'Duas entradas do arquivo têm o mesmo id.';

  @override
  String get ecuStudioLoggerEcuHeading => 'Conexão com a ECU para o registro';

  @override
  String ecuStudioLoggerEcuAddress(String request, String response) {
    return 'Endereço da ECU do motor presumido por este perfil: requisição $request, resposta $response. Não pode ser alterado aqui.';
  }

  @override
  String get ecuStudioLoggerEcuConnect => 'Conectar à ECU para registrar';

  @override
  String get ecuStudioLoggerEcuConnectHint =>
      'Envia uma requisição de inicialização SSM pela sessão de adaptador aberta. O logger apenas lê; não grava nada na ECU.';

  @override
  String get ecuStudioLoggerEcuConnecting => 'Aguardando a resposta da ECU…';

  @override
  String get ecuStudioLoggerEcuNeedsDefinition =>
      'Importe primeiro uma definição do logger.';

  @override
  String ecuStudioLoggerEcuNotConnected(String reason) {
    return 'A conexão com a ECU não foi estabelecida. $reason';
  }

  @override
  String ecuStudioLoggerEcuId(String id) {
    return 'ID retornado pela ECU (hex): $id';
  }

  @override
  String get ecuStudioLoggerEcuIdUnknown =>
      'ID da ECU: desconhecido. A ECU respondeu, mas não oferece suporte a nenhuma entrada desta definição, e nesse caso o ID não é informado.';

  @override
  String ecuStudioLoggerEcuSupported(int supported, int total) {
    return 'Esta ECU oferece suporte a $supported das $total entradas da definição.';
  }

  @override
  String get ecuStudioLoggerEcuUnavailableHeading =>
      'Entradas indisponíveis, por motivo';

  @override
  String ecuStudioLoggerEcuUnavailableCount(int count) {
    return 'Entradas com este motivo: $count. Toque para listá-las.';
  }

  @override
  String get ecuStudioLoggerUnavailableSelectionError =>
      'A entrada foi solicitada de uma forma que a definição não permite (id desconhecido, id repetido ou número de conversão inexistente).';

  @override
  String get ecuStudioLoggerUnavailableDerived =>
      'Parâmetro derivado: é calculado a partir de outros parâmetros, o que este logger não suporta.';

  @override
  String get ecuStudioLoggerUnavailableDefinitionDefect =>
      'A entrada está defeituosa no arquivo de definição (endereço, tamanho, bit, bit de capacidade ou rótulo).';

  @override
  String get ecuStudioLoggerUnavailableNoGate =>
      'A definição não indica nenhum bit de capacidade para esta entrada, então nada mostra que a ECU a suporta.';

  @override
  String get ecuStudioLoggerUnavailableGateUnknown =>
      'O byte de capacidade indicado pela definição fica fora da resposta da ECU, então o suporte é desconhecido.';

  @override
  String get ecuStudioLoggerUnavailableBitClear =>
      'O bit de capacidade desta entrada não está ativado na resposta da ECU.';

  @override
  String get ecuStudioLoggerUnavailableEcuIdNotListed =>
      'A definição não lista este ID de ECU para a entrada.';

  @override
  String get ecuStudioLoggerUnavailableEcuIdAmbiguous =>
      'A definição lista este ID de ECU mais de uma vez para a entrada, ou com um endereço que é recusado.';

  @override
  String get ecuStudioLoggerUnavailableNoConversion =>
      'A entrada não tem conversão, então seus bytes não podem ser transformados em um valor.';

  @override
  String get ecuStudioLoggerUnavailableConversionUnsupported =>
      'A conversão desta entrada não é compatível (expressão, formato numérico, tipo de armazenamento ou ordem dos bytes).';

  @override
  String get ecuStudioLoggerUnavailableWidthMismatch =>
      'O tipo de armazenamento da conversão não corresponde ao número de bytes da entrada.';

  @override
  String get ecuStudioLoggerStartAlreadyActive =>
      'Outra operação do logger já está em andamento.';

  @override
  String get ecuStudioLoggerStartCapabilityMissing =>
      'A sessão de adaptador aberta não consegue endereçar uma única ECU, algo de que este logger precisa.';

  @override
  String get ecuStudioLoggerStartNoSelection =>
      'Nenhum parâmetro está selecionado.';

  @override
  String get ecuStudioLoggerStartLinkBusy =>
      'Uma requisição anterior ainda não foi liberada pelo adaptador. Aguarde um momento e tente novamente.';

  @override
  String get ecuStudioLoggerStartRetired =>
      'A conexão do adaptador mudou antes de a ECU responder.';

  @override
  String get ecuStudioLoggerStartStopped =>
      'Foi interrompida antes de a ECU responder.';

  @override
  String get ecuStudioLoggerStartInitNoAnswer =>
      'A ECU não respondeu à requisição de inicialização.';

  @override
  String get ecuStudioLoggerStartInitMalformed =>
      'Não foi possível interpretar a resposta da ECU à requisição de inicialização.';

  @override
  String get ecuStudioLoggerStartInitNegative =>
      'A ECU recusou a requisição de inicialização.';

  @override
  String get ecuStudioLoggerStartLinkFailure =>
      'O adaptador informou uma falha ao enviar a requisição.';

  @override
  String get ecuStudioLoggerStartNothingAvailable =>
      'Esta ECU não oferece suporte a nenhum dos parâmetros selecionados.';

  @override
  String get ecuStudioLoggerStartExceedsCap =>
      'Um parâmetro selecionado ocupa mais endereços do que uma requisição pode conter.';

  @override
  String get ecuStudioLoggerSelectionHeading => 'Parâmetros a registrar';

  @override
  String ecuStudioLoggerSelectionCount(int count, int cap) {
    return 'Selecionados: $count de no máximo $cap';
  }

  @override
  String ecuStudioLoggerSelectionRequests(int count) {
    return 'Requisições de leitura por ciclo para esta seleção: $count';
  }

  @override
  String get ecuStudioLoggerSelectionChoose => 'Escolher parâmetros';

  @override
  String get ecuStudioLoggerSelectionNeedsEcu =>
      'Conecte-se primeiro à ECU. Só é possível escolher parâmetros que ela suporta.';

  @override
  String get ecuStudioLoggerSelectionSearch => 'Pesquisar por nome ou id';

  @override
  String get ecuStudioLoggerSelectionNoMatch =>
      'Nenhum parâmetro suportado corresponde à pesquisa.';

  @override
  String ecuStudioLoggerSelectionCapReached(int cap) {
    return 'O limite de $cap parâmetros foi atingido. Remova um para adicionar outro.';
  }

  @override
  String get ecuStudioLoggerSelectionLocked =>
      'A seleção não pode mudar durante o registro. Pare o registro para alterá-la.';

  @override
  String get ecuStudioLoggerListClose => 'Fechar a lista';

  @override
  String get ecuStudioLoggerRunHeading => 'Registro ao vivo';

  @override
  String get ecuStudioLoggerRunStart => 'Iniciar o registro';

  @override
  String get ecuStudioLoggerRunStop => 'Parar o registro';

  @override
  String get ecuStudioLoggerRunStarting =>
      'Iniciando: aguardando a resposta da ECU…';

  @override
  String ecuStudioLoggerRunNotStarted(String reason) {
    return 'O registro não foi iniciado. $reason';
  }

  @override
  String ecuStudioLoggerRunStopped(String reason) {
    return 'O registro parou. $reason';
  }

  @override
  String get ecuStudioLoggerRunWaitingFirst => 'Aguardando a primeira amostra…';

  @override
  String get ecuStudioLoggerRunNoValue => 'Sem valor';

  @override
  String ecuStudioLoggerRunAge(String seconds) {
    return 'Última leitura válida: há $seconds s';
  }

  @override
  String get ecuStudioLoggerRunAgeNever =>
      'Ainda sem leitura válida nesta sessão';

  @override
  String get ecuStudioLoggerStopRequested => 'Você o parou.';

  @override
  String get ecuStudioLoggerStopAdapterClosed =>
      'A sessão do adaptador foi fechada ou o adaptador foi desconectado.';

  @override
  String get ecuStudioLoggerStopGenerationChanged =>
      'A conexão do adaptador mudou, então a ECU por trás dela pode não ser a mesma.';

  @override
  String get ecuStudioLoggerStopTooManyFailures =>
      'Muitas requisições de leitura falharam em sequência.';

  @override
  String get ecuStudioLoggerStopConsumerFailed =>
      'O app não conseguiu processar uma amostra.';

  @override
  String get ecuStudioLoggerStopScreenLeft => 'Esta tela foi fechada.';

  @override
  String get ecuStudioLoggerStopBackgrounded => 'O app foi para segundo plano.';

  @override
  String get ecuStudioLoggerStopEcuChanged =>
      'Uma ECU diferente daquela para a qual os parâmetros foram escolhidos respondeu. Nada foi lido. Conecte-se à ECU novamente.';

  @override
  String get ecuStudioLoggerStopGateRefused =>
      'A sessão do adaptador não liberou a leitura dos endereços deste registro. Nada foi lido.';

  @override
  String get ecuStudioLoggerValueOk => 'Lido com sucesso';

  @override
  String get ecuStudioLoggerValueStale => 'Desatualizado: não lido neste ciclo';

  @override
  String get ecuStudioLoggerValueMalformed => 'Resposta não utilizável';

  @override
  String get ecuStudioLoggerValueNoAnswer => 'Sem resposta da ECU';

  @override
  String get ecuStudioLoggerValueNegative => 'Recusado pela ECU';

  @override
  String get ecuStudioLoggerStatsHeading => 'Medido nesta sessão';

  @override
  String ecuStudioLoggerStatsRate(String value) {
    return 'Amostras por segundo (medido): $value';
  }

  @override
  String ecuStudioLoggerStatsLatency(String p50, String p95) {
    return 'Latência das requisições (medida): p50 $p50 ms, p95 $p95 ms';
  }

  @override
  String ecuStudioLoggerStatsErrors(int count) {
    return 'Leituras com falha: $count';
  }

  @override
  String ecuStudioLoggerStatsSkipped(int count) {
    return 'Ciclos ignorados: $count';
  }

  @override
  String ecuStudioLoggerStatsElapsed(String time) {
    return 'Tempo decorrido: $time';
  }

  @override
  String get ecuStudioLoggerUnknown => 'desconhecido';

  @override
  String get ecuStudioLoggerExportHeading => 'Exportar esta sessão';

  @override
  String get ecuStudioLoggerExportNotPersisted =>
      'As amostras ficam apenas na memória. Nada é salvo a menos que você exporte.';

  @override
  String ecuStudioLoggerExportBuffered(int count) {
    return 'Amostras na memória: $count';
  }

  @override
  String ecuStudioLoggerExportDropped(int count, int cap) {
    return 'Amostras antigas descartadas: $count. A memória guarda no máximo $cap amostras, então a exportação não as conterá.';
  }

  @override
  String get ecuStudioLoggerExportIncludeEcuId =>
      'Incluir o ID da ECU no arquivo';

  @override
  String get ecuStudioLoggerExportButton => 'Exportar um arquivo CSV';

  @override
  String get ecuStudioLoggerExportWriting => 'Gravando o arquivo…';

  @override
  String ecuStudioLoggerExportDone(int count, String path) {
    return '$count amostras exportadas para: $path';
  }

  @override
  String get ecuStudioLoggerExportFailedNoSamples =>
      'Não há amostras para exportar.';

  @override
  String get ecuStudioLoggerExportFailedBusy =>
      'Outra operação de arquivo está em andamento. Tente novamente quando ela terminar.';

  @override
  String get ecuStudioLoggerExportFailedStorage =>
      'Não foi possível gravar o arquivo. Nada foi exportado.';

  @override
  String get ecuStudioSimTitle => 'Simulador do fluxo de programação';

  @override
  String get ecuStudioSimBanner =>
      'Simulação. Nenhum adaptador ou veículo está envolvido. Nada aqui programa uma ECU real.';

  @override
  String get ecuStudioSimNotAvailable =>
      'Programar uma ECU real não está disponível neste app. Continua desativado até passar pela qualificação em bancada e pela aprovação humana.';

  @override
  String get ecuStudioSimLoading => 'Carregando a ECU simulada';

  @override
  String get ecuStudioSimLoadFailed =>
      'Não foi possível carregar o perfil de referência sintético, então a simulação não pode começar.';

  @override
  String get ecuStudioSimSetupHeading => 'Configuração simulada';

  @override
  String get ecuStudioSimInputsHeading =>
      'Entradas simuladas da verificação prévia (ative para fazer uma falhar)';

  @override
  String get ecuStudioSimFaultHeading =>
      'Falha simulada para a próxima programação';

  @override
  String get ecuStudioSimRunHeading => 'Execução simulada';

  @override
  String get ecuStudioSimChecksHeading => 'Verificações prévias simuladas';

  @override
  String get ecuStudioSimStepsHeading => 'Etapas simuladas';

  @override
  String get ecuStudioSimResultHeading => 'Resultado simulado';

  @override
  String get ecuStudioSimJournalHeading =>
      'Registro simulado (somente leitura)';

  @override
  String get ecuStudioSimOracleHeading =>
      'ECU simulada: o que aconteceu fisicamente no modelo';

  @override
  String get ecuStudioSimProfile =>
      'Perfil: ECU de referência sintética (simulação, não é um veículo real)';

  @override
  String ecuStudioSimImage(String hash) {
    return 'Imagem simulada a gravar, SHA-256: $hash';
  }

  @override
  String get ecuStudioSimBackupNone =>
      'Ainda não há backup simulado. Execute primeiro a leitura de backup simulada.';

  @override
  String ecuStudioSimBackupVerified(String hash) {
    return 'Backup simulado: lido duas vezes pela simulação, as duas passagens idênticas. SHA-256: $hash';
  }

  @override
  String get ecuStudioSimBackupUnverified =>
      'Backup simulado lido por completo só uma vez; a segunda passagem não o confirmou.';

  @override
  String get ecuStudioSimBackupPartial =>
      'Backup simulado incompleto: alguns bytes nunca foram lidos.';

  @override
  String get ecuStudioSimInputSupplyStale =>
      'Leitura da alimentação antiga demais';

  @override
  String get ecuStudioSimInputSupplyOutOfRange =>
      'Alimentação fora da faixa simulada';

  @override
  String get ecuStudioSimInputStorageLow =>
      'Armazenamento do telefone insuficiente';

  @override
  String get ecuStudioSimInputVehicleMoving => 'Veículo informado em movimento';

  @override
  String get ecuStudioSimInputLinkNotOwned =>
      'Conexão não reservada com exclusividade';

  @override
  String get ecuStudioSimInputAdapterNotAllowed =>
      'Adaptador fora da lista permitida';

  @override
  String get ecuStudioSimInputBackupMissing => 'Nenhum backup fornecido';

  @override
  String get ecuStudioSimInputChecksumMismatch =>
      'Checksum da imagem incorreto';

  @override
  String get ecuStudioSimInputImageNotReviewed =>
      'Imagem diferente da revisada';

  @override
  String get ecuStudioSimFaultKindLabel => 'Falha a injetar (simulação)';

  @override
  String get ecuStudioSimFaultStepLabel => 'Na etapa (simulação)';

  @override
  String get ecuStudioSimFaultNone => 'Sem falha';

  @override
  String get ecuStudioSimFaultLinkLossBeforeBytes =>
      'Conexão perdida antes de enviar qualquer byte';

  @override
  String get ecuStudioSimFaultLinkLossAfterPartialBytes =>
      'Conexão perdida após parte da solicitação';

  @override
  String get ecuStudioSimFaultLinkLossAfterAcceptance =>
      'Conexão perdida após a ECU aceitar, antes da resposta';

  @override
  String get ecuStudioSimFaultNegativeResponse => 'Resposta negativa';

  @override
  String get ecuStudioSimFaultMissingResponse =>
      'Sem resposta (a solicitação se perdeu)';

  @override
  String get ecuStudioSimFaultTimeout =>
      'Tempo esgotado (a ECU agiu, a resposta chegou tarde)';

  @override
  String get ecuStudioSimFaultWatchdogExpiry =>
      'Expiração do watchdog (a ECU sai do modo de programação)';

  @override
  String get ecuStudioSimFaultBusError => 'Erro de barramento';

  @override
  String get ecuStudioSimFaultIdentityChanged => 'Outra ECU responde';

  @override
  String get ecuStudioSimFaultCompetingRequest =>
      'Uma solicitação concorrente impede o envio da nossa';

  @override
  String get ecuStudioSimFaultSupplyDrop => 'Queda da alimentação';

  @override
  String get ecuStudioSimFaultCorruptedImageBlock =>
      'Bloco gravado danificado em trânsito';

  @override
  String get ecuStudioSimFaultVerificationMismatch =>
      'A verificação não confere';

  @override
  String get ecuStudioSimFaultCorruptedReadBlock =>
      'Bloco lido danificado em trânsito';

  @override
  String get ecuStudioSimFaultAcknowledgedWithoutEffect =>
      'Confirmado sem efeito';

  @override
  String get ecuStudioSimFaultJournalStorageFailure =>
      'Falha ao salvar o registro';

  @override
  String get ecuStudioSimFaultProcessDeath => 'Processo do app interrompido';

  @override
  String get ecuStudioSimFaultDuplicateTaps =>
      'Toques duplicados em consentir e iniciar';

  @override
  String get ecuStudioSimStepIdentify => 'Identificar a ECU (simulação)';

  @override
  String get ecuStudioSimStepMeasureSupply => 'Medir a alimentação (simulação)';

  @override
  String get ecuStudioSimStepEnterProgramming =>
      'Entrar no modo de programação (simulação)';

  @override
  String get ecuStudioSimStepRead => 'Ler a memória (simulação)';

  @override
  String get ecuStudioSimStepErase => 'Apagar (simulação)';

  @override
  String get ecuStudioSimStepWrite => 'Gravar (simulação)';

  @override
  String get ecuStudioSimStepVerify => 'Verificar (simulação)';

  @override
  String get ecuStudioSimStepLeaveProgramming =>
      'Sair do modo de programação (simulação)';

  @override
  String get ecuStudioSimStepObserve => 'Observar a ECU (simulação)';

  @override
  String ecuStudioSimStepRequests(int count) {
    return 'Solicitações recebidas pela ECU simulada: $count';
  }

  @override
  String get ecuStudioSimStateUnsupported => 'Não suportado (simulação)';

  @override
  String get ecuStudioSimStatePreflight => 'Verificação prévia (simulação)';

  @override
  String get ecuStudioSimStateAwaitingAuthorization =>
      'Aguardando o consentimento (simulação)';

  @override
  String get ecuStudioSimStatePrepared => 'Pronto para iniciar (simulação)';

  @override
  String get ecuStudioSimStateBackingUp => 'Lendo a ECU (simulação)';

  @override
  String get ecuStudioSimStateBackupVerified => 'Backup conferido (simulação)';

  @override
  String get ecuStudioSimStateErasing => 'Apagando (simulação)';

  @override
  String get ecuStudioSimStateWriting => 'Gravando (simulação)';

  @override
  String get ecuStudioSimStateVerifying => 'Verificando (simulação)';

  @override
  String get ecuStudioSimStateRefused =>
      'Parado, nada destrutivo feito (simulação)';

  @override
  String get ecuStudioSimStateInterrupted =>
      'Interrompido, é preciso observar (simulação)';

  @override
  String get ecuStudioSimStateOutcomeUnknown =>
      'Resultado desconhecido (simulação)';

  @override
  String get ecuStudioSimStateRecoveryRequired =>
      'Recuperação necessária (simulação)';

  @override
  String get ecuStudioSimStateVerified =>
      'Verificado em um dispositivo (nunca alcançado em uma simulação)';

  @override
  String get ecuStudioSimStateCompletedSimulated => 'Simulação concluída';

  @override
  String get ecuStudioSimNoSession => 'Ainda não há sessão simulada';

  @override
  String get ecuStudioSimCertaintyNotSent => 'Não enviado (simulação)';

  @override
  String get ecuStudioSimCertaintyAcknowledged =>
      'Enviado e confirmado (simulação)';

  @override
  String get ecuStudioSimCertaintyNoAnswer =>
      'Enviado, sem resposta (simulação)';

  @override
  String get ecuStudioSimCertaintyPartial =>
      'Enviado em parte ou desconhecido (simulação)';

  @override
  String get ecuStudioSimCertaintyRefused => 'Recusado pela ECU (simulação)';

  @override
  String get ecuStudioSimCertaintyNone =>
      'Ainda nenhuma solicitação deste tipo (simulação)';

  @override
  String get ecuStudioSimCheckPassed => 'Aprovada (simulação)';

  @override
  String get ecuStudioSimCheckBlocked => 'Bloqueada (simulação)';

  @override
  String get ecuStudioSimCheckNotConfirmed => 'Não confirmada (simulação)';

  @override
  String get ecuStudioSimChecksNote =>
      'Uma verificação só aparece como aprovada quando toda a verificação prévia simulada está livre. Algumas não são avaliadas quando outra bloqueia.';

  @override
  String get ecuStudioSimBlockerEligibility => 'O perfil permite esta operação';

  @override
  String get ecuStudioSimBlockerIdentityConnection =>
      'A identidade foi lida nesta conexão';

  @override
  String get ecuStudioSimBlockerOperation =>
      'A operação combina com o trabalho';

  @override
  String get ecuStudioSimBlockerRequirementsAbsent =>
      'Os requisitos de programação estão declarados';

  @override
  String get ecuStudioSimBlockerRequirementsBinding =>
      'Os requisitos pertencem a esta revisão exata do perfil';

  @override
  String get ecuStudioSimBlockerReadableRegions =>
      'As regiões legíveis estão declaradas dentro da memória';

  @override
  String get ecuStudioSimBlockerProgrammableRegions =>
      'As regiões programáveis são permitidas e não se sobrepõem';

  @override
  String get ecuStudioSimBlockerRecovery =>
      'Uma recuperação foi demonstrada para este perfil';

  @override
  String get ecuStudioSimBlockerImageHash => 'A imagem é a que foi revisada';

  @override
  String get ecuStudioSimBlockerImageLength =>
      'O tamanho da imagem combina com o perfil';

  @override
  String get ecuStudioSimBlockerChecksumLayout =>
      'A tabela de checksum está declarada';

  @override
  String get ecuStudioSimBlockerChecksum => 'O checksum da imagem está correto';

  @override
  String get ecuStudioSimBlockerEditOutside =>
      'As alterações ficam dentro das regiões permitidas';

  @override
  String get ecuStudioSimBlockerBackupAbsent => 'Há um backup';

  @override
  String get ecuStudioSimBlockerBackupInvalid =>
      'O backup está completo e pertence a este perfil';

  @override
  String get ecuStudioSimBlockerBackupNotVerified =>
      'O backup foi lido duas vezes com resultados idênticos';

  @override
  String get ecuStudioSimBlockerSupplyRange =>
      'Há uma faixa de alimentação declarada';

  @override
  String get ecuStudioSimBlockerSupplyMeasured => 'A alimentação foi medida';

  @override
  String get ecuStudioSimBlockerSupplyFresh =>
      'A leitura da alimentação é recente';

  @override
  String get ecuStudioSimBlockerSupplyInRange =>
      'A alimentação está dentro da faixa declarada';

  @override
  String get ecuStudioSimBlockerStorage => 'Armazenamento livre suficiente';

  @override
  String get ecuStudioSimBlockerStationary =>
      'O veículo foi medido como parado';

  @override
  String get ecuStudioSimBlockerLinkOwnership =>
      'A conexão está reservada com exclusividade';

  @override
  String get ecuStudioSimBlockerCompetingSession =>
      'Nenhuma outra sessão está ativa';

  @override
  String get ecuStudioSimBlockerCompetingActivity =>
      'Nenhuma outra atividade de diagnóstico na conexão';

  @override
  String get ecuStudioSimBlockerAdapter =>
      'O adaptador está na lista permitida';

  @override
  String get ecuStudioSimBlockerBackendIdentityObserved =>
      'A ECU se identificou';

  @override
  String get ecuStudioSimBlockerBackendIdentityMatch =>
      'A ECU é a de onde veio o backup';

  @override
  String get ecuStudioSimBlockerPriorSession =>
      'Nenhuma sessão anterior ficou sem observação';

  @override
  String get ecuStudioSimBlockerJournal => 'O registro pode ser gravado';

  @override
  String get ecuStudioSimInterruptionNotSent =>
      'Interrupção: solicitação comprovadamente não enviada (simulação)';

  @override
  String get ecuStudioSimInterruptionAccepted =>
      'Interrupção: solicitação possivelmente aceita (simulação)';

  @override
  String get ecuStudioSimInterruptionInProgress =>
      'Interrupção: programação em andamento (simulação)';

  @override
  String get ecuStudioSimInterruptionUnknown =>
      'Interrupção: resultado desconhecido (simulação)';

  @override
  String get ecuStudioSimInterruptionNotVerified =>
      'Interrupção: concluído mas não verificado (simulação)';

  @override
  String get ecuStudioSimInterruptionNonresponsive =>
      'Interrupção: verificado mas não responde (simulação)';

  @override
  String ecuStudioSimGuidanceRecipe(String recipes) {
    return 'Recuperação (simulação): o perfil declara um procedimento demonstrado para este tipo de interrupção: $recipes';
  }

  @override
  String get ecuStudioSimGuidanceExternal =>
      'Recuperação (simulação): nenhuma recuperação foi demonstrada para este tipo de interrupção. Procure um técnico qualificado ou o fabricante.';

  @override
  String get ecuStudioSimCancelStopped =>
      'Cancelado: a sessão simulada parou de forma limpa.';

  @override
  String get ecuStudioSimCancelRequested =>
      'Cancelamento solicitado: a execução simulada para no próximo ponto seguro.';

  @override
  String get ecuStudioSimCancelRefusedDestructive =>
      'Não é possível cancelar na fase destrutiva (simulação). Nada foi alterado.';

  @override
  String get ecuStudioSimCancelNothing => 'Nada a cancelar (simulação).';

  @override
  String get ecuStudioSimReentryNothing =>
      'Reinício a partir do registro (simulação): nada a recuperar.';

  @override
  String get ecuStudioSimReentryRebuilt =>
      'Reinício a partir do registro (simulação): a sessão anterior foi reconstruída só para observação. Ela não pode continuar.';

  @override
  String get ecuStudioSimReentryBusy =>
      'Reinício a partir do registro (simulação): outra sessão ocupa o lugar.';

  @override
  String get ecuStudioSimReentryOtherBackend =>
      'Reinício a partir do registro (simulação): o registro foi gravado por outro tipo de backend.';

  @override
  String get ecuStudioSimPreflightBackup =>
      'Verificação prévia: leitura de backup simulada';

  @override
  String get ecuStudioSimPreflightProgram =>
      'Verificação prévia: programação simulada';

  @override
  String get ecuStudioSimConsent => 'Dar consentimento (simulação)';

  @override
  String get ecuStudioSimDecline => 'Não consentir';

  @override
  String get ecuStudioSimStart => 'Iniciar execução simulada';

  @override
  String get ecuStudioSimCancel => 'Cancelar execução simulada';

  @override
  String get ecuStudioSimObserve => 'Observar a ECU simulada';

  @override
  String get ecuStudioSimRestart => 'Simular a morte do processo e reiniciar';

  @override
  String get ecuStudioSimReset => 'Redefinir a simulação';

  @override
  String get ecuStudioSimConsentTitle =>
      'Consentimento para esta sessão simulada';

  @override
  String get ecuStudioSimConsentBackup =>
      'A simulação coloca a ECU simulada no modo de programação e lê toda a memória duas vezes. Nada é apagado nem gravado. Nenhum adaptador ou veículo está envolvido.';

  @override
  String ecuStudioSimConsentProgram(String regions, String hash) {
    return 'A simulação lê a ECU simulada para conferi-la com o backup simulado, depois apaga e grava estas regiões simuladas: $regions, com a imagem simulada (SHA-256 $hash), e as verifica. Nenhum adaptador ou veículo está envolvido.';
  }

  @override
  String get ecuStudioSimRunning => 'Execução simulada em andamento';

  @override
  String get ecuStudioSimProcessStopped =>
      'O processo simulado do app foi interrompido. O objeto de sessão não existe mais. Só é possível seguir com um reinício a partir do registro, e ele apenas observará.';

  @override
  String get ecuStudioSimSecondTapRejected =>
      'Um segundo consentimento e um segundo início chegaram enquanto os primeiros estavam em andamento e foram recusados (simulação).';

  @override
  String get ecuStudioSimJournalEmpty =>
      'Ainda não há linhas de registro simuladas.';

  @override
  String get ecuStudioSimJournalDamaged => 'Linha danificada (ilegível)';

  @override
  String ecuStudioSimJournalLine(String state, String time, String session) {
    return '$state às $time, sessão $session';
  }

  @override
  String get ecuStudioSimJournalSimulatedFlag => 'Marcado como simulação';

  @override
  String ecuStudioSimOracleErases(int count) {
    return 'Apagamentos feitos pelo modelo: $count';
  }

  @override
  String ecuStudioSimOracleWrites(int count) {
    return 'Gravações feitas pelo modelo: $count';
  }

  @override
  String ecuStudioSimOracleBytesWritten(int count) {
    return 'Bytes gravados pelo modelo: $count';
  }

  @override
  String ecuStudioSimOracleRefusals(int count) {
    return 'Solicitações recusadas pelo modelo: $count';
  }

  @override
  String ecuStudioSimOracleWatchdog(int count) {
    return 'Reinícios do watchdog no modelo: $count';
  }

  @override
  String ecuStudioSimOracleBelief(int count) {
    return 'O que a sessão acredita ter enviado: $count solicitações de alteração';
  }

  @override
  String ecuStudioSimOracleReceived(int count) {
    return 'O que a ECU simulada recebeu: $count solicitações de alteração';
  }

  @override
  String get ecuStudioSimOracleInProgramming =>
      'O modelo está no modo de programação';

  @override
  String get ecuStudioSimOracleNotInProgramming =>
      'O modelo não está no modo de programação';

  @override
  String get ecuStudioSimOracleMemoryImage =>
      'A memória do modelo agora contém a imagem simulada';

  @override
  String get ecuStudioSimOracleMemoryOriginal =>
      'A memória do modelo ainda contém o conteúdo original';

  @override
  String get ecuStudioSimOracleMemoryNeither =>
      'A memória do modelo não contém nem o original nem a imagem simulada';

  @override
  String ecuStudioSimOracleMemoryHash(String hash) {
    return 'SHA-256 da memória do modelo agora: $hash';
  }

  @override
  String get ecuStudioRomProfileCompatReferenceMatch =>
      'O tamanho do arquivo é igual ao tamanho da ROM do perfil, e o manifesto indica este mesmo perfil (ID, revisão e hash). É o que os documentos declaram. Isso não mostra de qual ECU o arquivo veio.';

  @override
  String get ecuStudioRomProfileCompatReferenceMismatch =>
      'O manifesto indica um perfil diferente (ID, revisão ou hash) do escolhido, então as tabelas ficam somente para visualização.';

  @override
  String get ecuStudioRomWhyProfileReference =>
      'O manifesto indica um perfil de ECU diferente (ID, revisão ou hash) do escolhido.';

  @override
  String get ecuStudioRomWhyOfflineEditDenied =>
      'As regras do perfil escolhido não permitem a edição offline.';

  @override
  String get ecuStudioRomEditRejectSharedBytes =>
      'Nada foi gravado: estes bytes também pertencem a uma tabela ou eixo que não pode ser editado.';

  @override
  String get ecuStudioRomChecksumLayoutUnconfirmed =>
      'Não foi possível confirmar a tabela de checksums para este arquivo, definição e perfil. Os checksums não são atualizados e nada pode ser exportado.';

  @override
  String get ecuStudioRomChecksumDestinationConflict =>
      'Um valor de checksum seria gravado em bytes que não podem mudar, como bytes protegidos, não lidos ou de preenchimento, o ID interno ou outra tabela. Nada pode ser exportado.';

  @override
  String get ecuStudioRomBlockerReferenceMissing =>
      'O manifesto não indica o perfil de ECU ao qual o arquivo se destina.';

  @override
  String get ecuStudioRomBlockerSyntheticProfile =>
      'O perfil escolhido é um perfil sintético de teste e não descreve nenhuma ECU real.';

  @override
  String get ecuStudioRomBlockerAncestry =>
      'Este arquivo é uma exportação editada que este app não consegue rastrear até um original com um manifesto correspondente. Só uma exportação continuada nesta sessão pode ser rastreada, e apenas se o original foi aberto com o seu manifesto.';

  @override
  String get ecuStudioRomBlockerNotReadHere =>
      'Este app não lê arquivos ROM de uma ECU, então não verificou nenhum arquivo como lido de uma ECU. O que um manifesto declara não conta para isso.';

  @override
  String get ecuStudioRomRefusedLayoutUnconfirmed =>
      'Nada foi exportado: a definição e o perfil não confirmam onde fica a tabela de checksums, quantas entradas ela tem nem como é calculada.';

  @override
  String get ecuStudioRomRefusedDestination =>
      'Nada foi exportado: um valor de checksum seria gravado em bytes que não podem mudar.';

  @override
  String get ecuStudioRomRefusedIdentification =>
      'Nada foi exportado: o arquivo editado deixaria de corresponder ao ID interno da sua definição.';

  @override
  String get ecuStudioRomContinueExport =>
      'Continuar editando a exportação salva';

  @override
  String get ecuStudioRomContinuedExport =>
      'Continuação de uma exportação salva nesta sessão. O registro dessa edição só é mantido enquanto esta tela estiver aberta.';

  @override
  String get ecuStudioRomOriginRecordedReadback =>
      'O manifesto registra este arquivo como lido de uma ECU. Este app não consegue confirmar isso, então trata o arquivo como importado.';
}

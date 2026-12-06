# CineShow: auditoria de catálogo e APIs (06/12/2026)

Consultas de metadados nesta data, sem reprodução, login ou credencial privada.
Um catálogo responder não confirma a disponibilidade de todos os vídeos.

| Integração | Resultado observado |
|---|---|
| SuperFlix | A origem anterior devolveu HTTP 301. O destino confirmado devolveu páginas de filmes/séries e JSON com 327 canais e 86 eventos; a validação do app e do espelho descartou entradas não exibíveis, deixando 316 canais e 86 eventos no teste do espelho. |
| Xonados | O conector de catálogo reconheceu 6 registros. |
| Novelasflix | Catálogo HTTP 200; a busca de teste retornou um resultado para cada uma das duas consultas. |
| Amyflix, Animes Online e Mega Filmes | Catálogos HTTP 200, com marcação de títulos reconhecível. |
| TV Aberta | Novelas: JSON válido, 125 entradas. Canais: a rota anterior devolveu HTML no lugar do JSON e a rota pública anunciada respondeu HTTP 403 nesta rede de teste; não se contornou o bloqueio. |
| RTFilmes/Pobreflix e Tontons/TopFlix | Sequências de redirecionamentos entre domínios, sem origem nova estável confirmada. Não foi ampliada a lista de domínios desses provedores. |
| GitHub | API da última release retornou v0.6.6 com APK oficial e digest. Reservas de canais e agenda responderam com JSON. |
| IPTV-org | Catálogos de canais, streams e logos responderam com JSON válido. Não houve tentativa de reproduzir canais. |
| IMDb | Sugestões retornaram JSON. Página de detalhe de teste retornou HTTP 202 sem os metadados esperados. |
| TMDb (imagem) | A imagem de amostra do catálogo retornou HTTP 200 com JPEG. |
| Rotten Tomatoes e Wikidata | A página pública de busca e o endpoint SPARQL responderam. Isso não confirma metadados para todos os títulos. |
| OMDb e API opcional do CineShow | OMDb exige chave (HTTP 401 sem chave); não se usaram credenciais. A API própria foi validada localmente, sem pressupor hospedagem de produção. |

Mudanças: origem confirmada do SuperFlix, compatibilidade com reservas anteriores, recuperação de cache e respostas vazias, validação do atualizador e destaque de títulos recém-chegados ao catálogo do aparelho na Home. A Home agora permite atualizar explicitamente e informa a última atualização; a ordenação não afirma que esses títulos são lançamentos inéditos. Assinatura, número da versão e configuração de credenciais não foram alterados.

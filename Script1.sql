



/* ==================================================================================================================== */
/* ===== DEBUT #TMP_HSTG ============================================================================================== */
/* ==================================================================================================================== */     


        SELECT PLANIFICATION.ID_SEANCE,
               PLANIFICATION.PLG_DATE,
               PLANIFICATION.PLG_DUREE,
               PLANIFICATION.PLG_REAL,
               PLANIFICATION.PLG_NATURE,
               
               INSCRIPTION.ID_ACTION,
               INSCRIPTION.INS_ACTION AS ID_INSCR,
               INSCRIPTION.STG, 
               INSCRIPTION.ID_STG,
               PLANIFICATION.STG_DUREE_PREV,
               PLANIFICATION.STG_DUREE_REAL,
               
               Case when INSCRIPTION.ID_ACTION IN (SELECT SENTITE FROM dbo.RPT_TRFPARAM with(NOLOCK) WHERE SSELECTION=@AUTO_IdSelection) then INSCRIPTION.CODELOT else '' end AS CODELOT

                       
        INTO #TMP_HSTG   
        
        
        FROM    (
                -- ===== REQUETE D'ANALYSE DES INSCRIPTIONS   
                SELECT distinct case when Substring(LIB_LOT_BASE.CCODE,1,3)='SOC' then ACT_BASE.SDISPOSITIF 
                                                                                  else ISNULL(ACT_MERE.SDISPOSITIF,ISNULL(ACT_GENE.SDISPOSITIF,ACT_BASE.SDISPOSITIF)) 
                                                                                  end as ID_ACTION,

                                ISNULL(INS_MERE.SINSCR,INS_BASE.SINSCR) as INS_ACTION,
                                CONCAT(CONCAT(STG.CNOM,' '),STG.CPRENOM) AS STG,
                                STG.SPERSONNE AS ID_STG,
                                
                                ISNULL(case when Substring(LIB_LOT_BASE.CCODE,1,3)='SOC' then case when LIB_LOT_BASE.SCONSTANTE=@Param_1 then LIB_LOT_BASE.CCODE else '' end
                                                                                         else case when LIB_LOT_MERE.SCONSTANTE=@Param_1 then LIB_LOT_MERE.CCODE else '' end 
                                                                                         end,'') AS CODELOT                                                                            
        
                FROM INSCR AS INS_BASE WITH(NOLOCK)
                JOIN DISPO AS ACT_BASE WITH(NOLOCK) ON ACT_BASE.SDISPOSITIF=INS_BASE.SDISPOSITIF
        
                        LEFT JOIN INSCR_INSCR AS L_INSCR WITH(NOLOCK) ON L_INSCR.INI_SINSCR_FILLE=INS_BASE.SINSCR 
                        LEFT JOIN INSCR AS INS_MERE WITH(NOLOCK) ON INS_MERE.SINSCR=L_INSCR.INI_SINSCR_MERE
                        LEFT JOIN DISPO AS ACT_MERE WITH(NOLOCK) ON ACT_MERE.SDISPOSITIF=INS_MERE.SDISPOSITIF
                        
                        LEFT JOIN DISPO_DISPO AS L_ACTION WITH(NOLOCK) ON ACT_BASE.SDISPOSITIF=L_ACTION.DID_SDISPO_FILS
                        LEFT JOIN DISPO AS ACT_GENE WITH(NOLOCK) ON L_ACTION.DID_SDISPO_PERE=ACT_GENE.SDISPOSITIF
                
                JOIN PERSONNE AS STG WITH(NOLOCK) ON STG.SENTITE=INS_BASE.SENTSTAGI
                
                LEFT JOIN ZONELIBREDONNEE AS NUM_LOT_BASE WITH (NOLOCK) ON NUM_LOT_BASE.ZLDO_SDESCRIPTIONZONELIBRE = 76 AND NUM_LOT_BASE.ZLDO_SENTITE=INS_BASE.SINSCR
                        LEFT JOIN CONSTANTE AS LIB_LOT_BASE WITH(NOLOCK) ON (NUM_LOT_BASE.ZLDO_CVALEUR=LIB_LOT_BASE.SCONSTANTE)
                        
                LEFT JOIN ZONELIBREDONNEE AS NUM_LOT_MERE WITH (NOLOCK) ON NUM_LOT_MERE.ZLDO_SDESCRIPTIONZONELIBRE = 76 AND NUM_LOT_MERE.ZLDO_SENTITE=INS_MERE.SINSCR
                        LEFT JOIN CONSTANTE AS LIB_LOT_MERE WITH(NOLOCK) ON (NUM_LOT_MERE.ZLDO_CVALEUR=LIB_LOT_MERE.SCONSTANTE)                        
        
                WHERE DATEPART(year,ISNULL(ACT_MERE.XDATDEB,ACT_BASE.XDATDEB))<=DATEPART(year,CONVERT(date,@Param_2)) 
                  AND DATEPART(year,ISNULL(ACT_MERE.XDATFIN,ACT_BASE.XDATFIN))>=DATEPART(year,CONVERT(date,@Param_2)) 

                ) AS INSCRIPTION  
        
        JOIN 
                (
                -- ===== REQUETE D'ANALYSE DE LA PLANIFICATION            
                SELECT INS_STG.SINSCR AS INS_STG, 
                       PLG.SEA_SSEANCE as ID_SEANCE,
                       CONVERT(VARCHAR(10), PLG.SEA_XDEBUT, 103) AS PLG_DATE,
                       PLG.SEA_DDUREE_REELLE as PLG_DUREE,
                       case when PLG.SEA_SETAT_SEANCE=1500007 then 'REAL' else 'PREV' end as PLG_REAL,
                       Case When L_THEME.SEE_SENTITEPLANIF=100444 then 'Entreprise' Else 'Centre' end as PLG_NATURE,
                       --L_THEME.SEE_SENTITEPLANIF as PLG_NATURE,
                       ISNULL(L_PLG.SEE_DDUREE_REELLE_SPECIFIQUE,PLG.SEA_DDUREE_REELLE) AS STG_DUREE_PREV,
                       ISNULL(L_PLG.SEE_DNBHEURE_PRESENCE,0) AS STG_DUREE_REAL
        
           
                FROM INSCR AS INS_STG WITH (NOLOCK)
                        JOIN ENTITE_PLANIFICATION WITH(NOLOCK) ON ENTITE_PLANIFICATION.EPL_SENTITE_EXT=INS_STG.SENTSTAGI 
                        JOIN PLAN_SEANCE_ENTITEPLANIF AS L_PLG WITH(NOLOCK) ON ENTITE_PLANIFICATION.EPL_SENTITEPLANIF=L_PLG.SEE_SENTITEPLANIF AND L_PLG.SEE_STYPE_ENTITEPLANIF=1900044
                        JOIN PLAN_SEANCE AS PLG WITH (NOLOCK) ON PLG.SEA_SSEANCE=L_PLG.SEE_SSEANCE AND
                                                                 convert(date,PLG.SEA_XDEBUT)>=convert(date,INS_STG.XFORMENTREE) AND 
                                                                 convert(date,PLG.SEA_XFIN)<=convert(date,INS_STG.XFORMSORTIE)
                                                         
                        JOIN PLAN_SEANCE_ENTITEPLANIF AS L_THEME WITH(NOLOCK) ON PLG.SEA_SSEANCE=L_THEME.SEE_SSEANCE AND L_THEME.SEE_STYPE_ENTITEPLANIF=1900048
        
                WHERE DATEPART(year,PLG.SEA_XDEBUT)=DATEPART(year,CONVERT(date,@Param_2))
                  AND DATEPART(month,PLG.SEA_XDEBUT)=DATEPART(month,CONVERT(date,@Param_2))

                ) AS PLANIFICATION ON INSCRIPTION.INS_ACTION=PLANIFICATION.INS_STG 
              		                    

/* ==================================================================================================================== */
/* ===== FIN #TMP_HSTG ================================================================================================ */
/* ==================================================================================================================== */  







/* ==================================================================================================================== */
/* ===== DEBUT #TTMP_INSCRIT ========================================================================================== */
/* ==================================================================================================================== */


        SELECT distinct ID_SEANCE,
                        PLG_REAL,
                        STG,
                        CODELOT,
    
                        case when CODELOT<>'' then STG_DUREE_REAL else 0 end as HSTG_LOT,
                        case when #TMP_HSTG.ID_STG in (SELECT distinct ID_STG FROM #TMP_HSTG WHERE CODELOT<>'') then 0 else STG_DUREE_REAL end as HSTG_AUTRE
       
       
        INTO #TMP_INSCRIT      
       
        FROM #TMP_HSTG 


/* ==================================================================================================================== */
/* ===== FIN #TTMP_INSCRIT ============================================================================================ */
/* ==================================================================================================================== */






/* ==================================================================================================================== */
/* ===== DEBUT #TMP_HSTG_PLAGE ======================================================================================== */
/* ==================================================================================================================== */

        SELECT ID_SEANCE,
               PLG_REAL,
    
               Sum(HSTG_LOT) as HSTG_LOT,
               Sum(HSTG_AUTRE) as HSTG_AUTRE 

       
       
        INTO #TMP_HSTG_PLAGE       
       
        FROM #TMP_INSCRIT 
         
        GROUP BY ID_SEANCE,
                 PLG_REAL
         
/* ==================================================================================================================== */
/* ===== FIN #TMP_HSTG_PLAGE ========================================================================================== */
/* ==================================================================================================================== */ 








/* ==================================================================================================================== */
/* ===== DEBUT #TMP_ACTION_LOT ======================================================================================== */
/* ==================================================================================================================== */

        SELECT distinct YEAR(PLG_DATE) AS ANNEE,
                        ID_SEANCE AS CODEPLAGE,

                        ACT_FORM.CREFERENCE + '|' +CONVERT(VARCHAR(10),ACT_FORM.SDISPOSITIF) as CODEACTION,
                        ACT_FORM.CCODEXT AS REFEXTACTION,
                        case when Substring(#TMP_HSTG.CODELOT,1,3)='SOC' then PRODUIT.PRD_CLIBELLE else '' end AS MATIERE,
                        CODELOT AS CODEGESTION,

                        MONTH(PLG_DATE) AS MOIS

        INTO #TMP_ACTION_LOT

        FROM #TMP_HSTG
        JOIN DISPO AS ACT_FORM WITH(NOLOCK) ON ACT_FORM.SDISPOSITIF=#TMP_HSTG.ID_ACTION
        LEFT JOIN PRODUIT WITH(NOLOCK) ON ACT_FORM.SPRODUIT=PRODUIT.PRD_SPRODUIT    

        WHERE #TMP_HSTG.ID_ACTION IN (SELECT SENTITE FROM dbo.RPT_TRFPARAM with(NOLOCK) WHERE SSELECTION=@AUTO_IdSelection) 
          AND CODELOT<>''
         
/* ==================================================================================================================== */
/* ===== FIN #TMP_ACTION_LOT ========================================================================================== */
/* ==================================================================================================================== */ 


/*

SELECT #TMP_ACTION_LOT.ANNEE,
       #TMP_ACTION_LOT.CODEPLAGE,
       --FORM.CODEFORMATEUR,
       #TMP_INSCRIT.STG AS FORMATEUR,
       FORM.DATEPLAGE,
       FORM.HEUREDEBUT,
       FORM.HEUREFIN,
       'OUI' AS TOPFORMATION,
       FORM.DUREE,
       case when #TMP_INSCRIT.PLG_REAL='REAL' then 1 else 0 end AS REALISE,
       #TMP_ACTION_LOT.CODEACTION,
       0 AS NB_HACC,
       #TMP_INSCRIT.HSTG_LOT AS NB_HSTGHSP,
       #TMP_INSCRIT.HSTG_AUTRE AS NB_HSTGAUTRE,
       0 AS COUTUNITAIRE,
       #TMP_INSCRIT.CODELOT AS CODEGESTION,
       #TMP_ACTION_LOT.MATIERE,
       #TMP_ACTION_LOT.MOIS,
       REFEXTANIM,
       #TMP_ACTION_LOT.REFEXTACTION




FROM #TMP_ACTION_LOT
JOIN #TMP_INSCRIT ON #TMP_ACTION_LOT.CODEPLAGE=#TMP_INSCRIT.ID_SEANCE

JOIN ( SELECT distinct PSE.SEE_SSEANCE as ID_SEANCE, 
                       CONVERT(VARCHAR(10),SEA_XDEBUT,103) as DATEPLAGE,
                       CONVERT(VARCHAR(8),SEA_XDEBUT,108)  as HEUREDEBUT,
                       CONVERT(VARCHAR(8),SEA_XFIN,108) as HEUREFIN,
                       P.SENTITE as CODEFORMATEUR, 
                       P.CENTEXT as REFEXTANIM,
                       ISNULL(P.CNOM,'')+ISNULL(' '+P.CPRENOM,'') as FORMATEUR,
                       ISNULL(PSE.SEE_DDUREE_REELLE_SPECIFIQUE,PLANIF.SEA_DDUREE_REELLE) as DUREE

               FROM PLAN_SEANCE AS PLANIF WITH (NOLOCK) 
               JOIN PLAN_SEANCE_ENTITEPLANIF AS PSE WITH(NOLOCK) ON PLANIF.SEA_SSEANCE=PSE.SEE_SSEANCE AND PSE.SEE_STYPE_ENTITEPLANIF = 1900043
               JOIN ENTITE_PLANIFICATION AS EPL WITH(NOLOCK) ON EPL.EPL_SENTITEPLANIF = PSE.SEE_SENTITEPLANIF  
               
               JOIN PERSONNE AS P WITH(NOLOCK) ON P.SENTITE = EPL.EPL_SENTITE_EXT 
               
     ) AS FORM ON (FORM.ID_SEANCE=#TMP_ACTION_LOT.CODEPLAGE)


*/




SELECT #TMP_ACTION_LOT.ANNEE,
       #TMP_ACTION_LOT.CODEPLAGE,
       FORM.CODEFORMATEUR,
       FORM.FORMATEUR,
       FORM.DATEPLAGE,
       FORM.HEUREDEBUT,
       FORM.HEUREFIN,
       'OUI' AS TOPFORMATION,
       FORM.DUREE,
       case when #TMP_HSTG_PLAGE.PLG_REAL='REAL' then 1 else 0 end AS REALISE,
       #TMP_ACTION_LOT.CODEACTION,
       0 AS NB_HACC,
       #TMP_HSTG_PLAGE.HSTG_LOT AS NB_HSTGHSP,
       #TMP_HSTG_PLAGE.HSTG_AUTRE AS NB_HSTGAUTRE,
       0 AS COUTUNITAIRE,
       #TMP_ACTION_LOT.CODEGESTION,
       #TMP_ACTION_LOT.MATIERE,
       #TMP_ACTION_LOT.MOIS,
       REFEXTANIM,
       #TMP_ACTION_LOT.REFEXTACTION




FROM #TMP_ACTION_LOT
JOIN #TMP_HSTG_PLAGE ON #TMP_ACTION_LOT.CODEPLAGE=#TMP_HSTG_PLAGE.ID_SEANCE

JOIN ( SELECT distinct PSE.SEE_SSEANCE as ID_SEANCE, 
                       CONVERT(VARCHAR(10),SEA_XDEBUT,103) as DATEPLAGE,
                       CONVERT(VARCHAR(8),SEA_XDEBUT,108)  as HEUREDEBUT,
                       CONVERT(VARCHAR(8),SEA_XFIN,108) as HEUREFIN,
                       P.SENTITE as CODEFORMATEUR, 
                       P.CENTEXT as REFEXTANIM,
                       ISNULL(P.CNOM,'')+ISNULL(' '+P.CPRENOM,'') as FORMATEUR,
                       ISNULL(PSE.SEE_DDUREE_REELLE_SPECIFIQUE,PLANIF.SEA_DDUREE_REELLE) as DUREE

               FROM PLAN_SEANCE AS PLANIF WITH (NOLOCK) 
               JOIN PLAN_SEANCE_ENTITEPLANIF AS PSE WITH(NOLOCK) ON PLANIF.SEA_SSEANCE=PSE.SEE_SSEANCE AND PSE.SEE_STYPE_ENTITEPLANIF = 1900043
               JOIN ENTITE_PLANIFICATION AS EPL WITH(NOLOCK) ON EPL.EPL_SENTITEPLANIF = PSE.SEE_SENTITEPLANIF  
               
               JOIN PERSONNE AS P WITH(NOLOCK) ON P.SENTITE = EPL.EPL_SENTITE_EXT 
               
     ) AS FORM ON (FORM.ID_SEANCE=#TMP_ACTION_LOT.CODEPLAGE)


UNION


SELECT 
       DATEPART(YEAR,ACTIVITE.XDEBUTREEL) AS ANNEE,
       ACTIVITE.SACTIVITE AS CODEPLAGE,
       ANIM.SENTITE AS CODEFORMATEUR,
       ISNULL(ANIM.CNOM+' ','')+ISNULL(ANIM.CPRENOM,'') AS FORMATEUR,
       CONVERT(VARCHAR(10),ACTIVITE.XDEBUTREEL,103) AS DATEPLAGE,
       CONVERT(VARCHAR(8),ACTIVITE.XDEBUTREEL,108) AS HEUREDEBUT,
       CONVERT(VARCHAR(8),ACTIVITE.XFINREEL,108) AS HEUREFIN,
       'NON' AS TOPFORMATION,
       CONVERT(dec(18,2),CONVERT(dec(18,2),ACTIVITE.IDUREEREEL)/60) AS DUREE,
       1 AS REALISE,
       DISPO.CREFERENCE+'|'+CONVERT(VARCHAR(10),DISPO.SDISPOSITIF) AS CODEACTION,
       CONVERT(dec(18,2),CONVERT(dec(18,2),ACTIVITE.IDUREEREEL)/60) AS NB_HACC,
       0 AS NB_HSTGHSP,
       0 AS NB_HSTGAUTRE,
       0 AS COUTUNITAIRE,
       (SELECT C.CCODE FROM CONSTANTE C WITH(NOLOCK) WHERE C.SCONSTANTE = @Param_1) AS CODEGESTION,
       '' AS MATIERE,
       DATEPART(MONTH,ACTIVITE.XDEBUTREEL) AS MOIS,
       ANIM.CENTEXT AS REFEXTANIM,
       DISPO.CCODEXT AS REFEXTACTION


FROM ACTIVITE WITH(NOLOCK)
INNER JOIN INSCR WITH(NOLOCK) ON INSCR.SINSCR = ACTIVITE.ACT_SINSCRIPTION AND ACTIVITE.SNATURE = 124241 AND INSCR.SINSCR IN (SELECT DISTINCT #TMP_HSTG.ID_INSCR FROM #TMP_HSTG WITH(NOLOCK) WHERE #TMP_HSTG.CODELOT<>'')
INNER JOIN PERSONNE STAGI WITH(NOLOCK) ON STAGI.SENTITE = INSCR.SENTSTAGI
INNER JOIN DISPO WITH(NOLOCK) ON DISPO.SDISPOSITIF = INSCR.SDISPOSITIF
                                 -- Filtre Action
                                 AND (DISPO.SDISPOSITIF IN (SELECT SENTITE FROM RPT_TRFPARAM with(NOLOCK) WHERE SSELECTION=@AUTO_IdSelection))
INNER JOIN PERSONNE ANIM WITH(NOLOCK) ON ANIM.SENTITE = ACTIVITE.SACTEUR
WHERE CONVERT(date,ACTIVITE.XDEBUTREEL) BETWEEN @Param_2 AND DATEADD(month,1,CONVERT(date,@Param_2))






DROP TABLE #TMP_HSTG
DROP TABLE #TMP_INSCRIT
DROP TABLE #TMP_ACTION_LOT
DROP TABLE #TMP_HSTG_PLAGE
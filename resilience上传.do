
///熵权法
///标准差标准化
global positive_var 教育支出百万元 人均地区生产总值元 建成区面积增长率 人均水资源立方米每人 人均公园绿地面积_平方米 建成区绿化覆盖率_ 工业固体废物综合利用率   生活垃圾无害化处理率 污水处理厂集中处理率 人均体育馆个每万人 人均医生人每万人 人均肉蛋奶kg每人 //正向指标
 
global negative_var 人口密度人平方公里 gdp工业废水排放量   gdp工业氮氧化物排放量吨 可吸入细颗粒物年平均浓度微克立方米  //负向指标
 
//下面的不变，包括正负项指标
global all_var $positive_var $negative_var
	foreach i in $positive_var {
		qui sum `i'
		gen x_`i'=(`i'-r(min))/(r(max)-r(min))
		replace x_`i'=0.0001 if x_`i'==0
	}
	foreach i in $negative_var {
		qui sum `i'
		gen x_`i'=(r(max)-`i')/(r(max)-r(min))
		replace x_`i'=0.0001 if x_`i'==0
	}
	//计算各指标的比重
	foreach i in $all_var {
		egen `i'_sum=sum(x_`i')
		gen y_`i'=x_`i'/`i'_sum
	}
	
	//根据比重计算各分量的信息熵
	gen n=_N
	foreach i in $all_var {
		gen y_lny_`i'=y_`i'*ln(y_`i')
		replace y_lny_`i'=0 if x_`i'==0
	}
	//求和
	foreach i in $all_var {
		egen y_lny_`i'_sum=sum(y_lny_`i')
	}
	//计算各指标的贡献总量。熵值ej
	foreach i in $all_var {
		gen E_`i'= -1/ln(n)*y_lny_`i'_sum
	}
	//计算各指标的权重，差异系数d
	foreach i in $all_var {
		gen d_`i'= 1-E_`i'
	}
	
	egen d_sum = rowtotal(d_*)
	foreach i in $all_var {
		gen W_`i'= d_`i'/d_sum
		
	}
	egen W=rowtotal(W_*)
	//计算综合得分
	foreach i in $all_var {
		gen Score_`i'= x_`i'*W_`i'
	}
	egen Score=rowtotal(Score_*)

gen newyy= Score*100


////实证部分
///Table 3
reghdfe  newyy  dddd  , absorb( idcode year) vce(cluster procode year)

reghdfe  newyy  dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人 , absorb( idcode year) vce(cluster procode year) 

reghdfe  newyy  dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人 , absorb( "procode#year") vce(cluster procode year) 

///删除掉不完全试点
drop if 低碳treat==0 & 数据中心treat>0
drop if 低碳treat==1 & 数据中心treat==0
reghdfe  newyy  dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, absorb( idcode year) vce(cluster idcode year)



////Table 4
///panelA 剔除a试点的样本数据，保留b“单试点”与“无试点”样本。
reghdfe  newyy 低碳did  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人 if treat==0, absorb( idcode year) vce(cluster procode year)

reghdfe  newyy 数据dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人 if treat==0, absorb( idcode year) vce(cluster  procode year)

///panelB 剔除所有“无试点”样本，设置“双试点”样本为实验组，“单试点”样本为对照组。
reghdfe  newyy dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人 if 低碳treat>0 |数据中心treat>0, absorb( idcode year) vce(cluster  procode year)

///panelC，在panelB基础上，再剔除已经拥有a但并未成为“双试点”的样本，以此作为b“单试点”与“双试点”对比的观测样本
drop if 低碳treat==0& 数据中心treat==0
drop if 数据中心treat>0 & treat==0
reghdfe  newyy 低碳did  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人 , absorb( idcode year) vce(cluster procode year)
 
drop if 低碳treat==0& 数据中心treat==0
drop if 低碳treat>0 & treat==0
reghdfe  newyy 数据dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人 if 低碳treat>0 | 数据中心treat>0, absorb( idcode year) vce(cluster  procode year)



///Table 5
///是以单试点城市样本为控制组，双试点为实验组。分别以先a后b的双试点城市样本和先b后a的双试点城市样本为实验组。
///删除双非试点
drop if 低碳treat==0 & 数据中心treat==0
// 生成滞后变量
bysort idcode: gen lag_pilot1 = L.低碳time
bysort idcode: gen lag_pilot2 = L.数据中心time
// 识别首次参与年份（从0到1的转变）
gen first_pilot1 = (低碳time == 1 & lag_pilot1 == 0)
gen first_pilot2 = (数据中心time == 1 & lag_pilot2 == 0)
// 保存首次参与年份
bysort idcode: egen year_pilot1 = min(cond(first_pilot1 == 1, year, .))
bysort idcode: egen year_pilot2 = min(cond(first_pilot2 == 1, year, .))
replace year_pilot1=0 if year_pilot1==.
replace year_pilot2=0 if year_pilot2==.
///开始正经的，删除先b后a的，再删除先a后b的。
drop if (year_pilot1> year_pilot2)&year_pilot2>0 
reghdfe  newyy dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人  ,absorb( idcode year) vce(cluster  procode year)
 
drop if (year_pilot1< year_pilot2)&year_pilot1>0 
reghdfe  newyy dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人 , absorb(idcode year ) vce(cluster procode  year)
  
///是以非试点城市样本为对控制组，分别以先低碳城市后国家绿色数据中心试点的双试点城市样本和先国家绿色数据中心试点后低碳城市的双试点城市样本为处理组
drop if 低碳treat==0 & 数据中心treat>0
drop if 低碳treat>0 & 数据中心treat==0
// 生成滞后变量
bysort idcode: gen lag_pilot1 = L.低碳time
bysort idcode: gen lag_pilot2 = L.数据中心time
// 识别首次参与年份（从0到1的转变）
gen first_pilot1 = (低碳time == 1 & lag_pilot1 == 0)
gen first_pilot2 = (数据中心time == 1 & lag_pilot2 == 0)
// 保存首次参与年份
bysort idcode: egen year_pilot1 = min(cond(first_pilot1 == 1, year, .))
bysort idcode: egen year_pilot2 = min(cond(first_pilot2 == 1, year, .))
replace year_pilot1=0 if year_pilot1==.
replace year_pilot2=0 if year_pilot2==.
///正经的
drop if (year_pilot1> year_pilot2)&year_pilot2>0 
reghdfe  newyy dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人 ,absorb( idcode year) vce(cluster  procode year)

drop if (year_pilot1< year_pilot2)&year_pilot1>0 
reghdfe  newyy dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人 , absorb( idcode year ) vce(cluster procode year)

 

///事件分析法 R语言
 



////安慰剂检验 figure 6
//陈强老师方式
reghdfe  newyy  dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人 , absorb( idcode year) vce(cluster procode year) 
estimates store did_new
didplacebo did_new, treatvar(dddd) pbounit rep(500) seed(1) 

///传统
cap earse simulations.dta
permute dddd beta = _b[dddd] se = _se[dddd] df = e(df_r), reps(500) seed(123) saving("simulations.dta") : reghdfe newyy dddd 第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, absorb(idcode year) vce(cluster procode year)
use simulations.dta, clear
gen t_value = beta / se
gen p_value = 2 * ttail(df, abs(beta/se))
dpplot beta, ///
mc(black) ms(O)  mlw(thin) /// 黑色空心圈（O表示空心圆）
xline(1.283, lc(black*0.5) lp(dash)) ///
xline(0, lc(black*0.5) lp(solid)) ///
xlabel(-0.5(0.2)1.5) ///
xtitle("", size(*0.8)) xlabel(, format(%4.1f) labsize(small)) ///
ytitle("", size(*0.8)) xlabel(, nogrid format(%4.1f) labsize(small)) ///
note("") caption("") ///
graphregion(fcolor(white) icolor(white) lcolor(white)) /// 白色背景，无边框
plotregion(fcolor(white) icolor(white) lcolor(white)) 
 
 

///双重机器学习 Table 6
 
global Y newyy  
global D dddd  
global X 第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人 i.idcode i.year

set seed 42 
ddml init partial, kfolds(5)
ddml E[D|X]: pystacked $D $X, type(reg) method(rf)
ddml E[Y|X]: pystacked $Y $X, type(reg) method(rf)
///kfolds(3) kfkfolds(5) kfolds(8)
///rf、lassocv、gradboost、nnet
///lassocv 部分线性模型、elasticcv 弹性网络、rf随机森林、nnet 神经网络、ridgecv 岭回归、svm 支持向量机、gradboost梯度提升
ddml crossfit
ddml estimate, robust
 
///机器学习稳健性检验：交互式模型
set seed 42 
ddml init interactive, kfolds(5)
ddml E[Y|X,D]: pystacked $Y $X, type(reg) method(rf)///这是重点
ddml E[D|X]: pystacked $D $X, type(reg) method(rf)///还有这里
ddml crossfit
ddml estimate, robust 
 
 
 
///其余稳健性检验Table 7
////psm-did
***PSM部分
set seed 10101
gen tmp = runiform()
sort tmp

***近邻匹配
psmatch2 treat 第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人 , out( newyy ) logit neighbor(1)  ate ties common
pstest 第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, both graph
psgraph

***核匹配
psmatch2 treat 第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人 , out( newyy ) kernel  ate ties logit common
pstest 第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, both graph
psgraph

***匹配后再回归
drop if _weight==.
reghdfe  newyy  dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, absorb( idcode year) vce(cluster procode year)
 
///稳健性检验，替换解释变量滞后一期[1]王海,闫卓毓,郭冠宇,等.数字基础设施政策与企业数字化转型：“赋能”还是“负能”?[J].数量经济技术经济研究,2023,40(05):5-23.       
 reghdfe  newyy l.dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, absorb( idcode year) vce(cluster procode year)

///稳健型时间
  reghdfe  newyy dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人 if year>2004 & year<2021, absorb( idcode year) vce(cluster procode year)
  
///稳健性样本剔除直辖市
drop if 地区=="北京"
drop if 地区=="上海"
drop if 地区=="天津"
drop if 地区=="重庆"

  reghdfe  newyy dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, absorb( idcode year) vce(cluster procode year)



///机制检验 Table 8
reghdfe  创新专利 dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, absorb( idcode year) vce(cluster idcode year)
reghdfe  创新人才 dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, absorb( idcode year) vce(cluster idcode year)
reghdfe  创新经费 dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, absorb( idcode year) vce(cluster idcode year)

reghdfe  lab dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, absorb( idcode year) vce(cluster idcode year)
reghdfe  money dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, absorb( idcode year) vce(cluster idcode year)
reghdfe  消费 dddd  第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, absorb( idcode year) vce(cluster idcode year)


 
///异质性检验 Table 9
reghdfe  newyy dddd ddddweizhi   第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, absorb( procode year) vce(cluster procode year)

reghdfe  newyy dddd ddddgong 第二产业增加值占GDP比重 第二产业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, absorb( idcode year) vce(cluster procode year)
 
reghdfe  newyy dddd ddddduiwai 第二产业增加值占GDP比重 第二产 业从业人员比重 房地产投资 地区生产总值增长率 人均占有耕地面积亩  财政收入 科研综合技术服务业从业人员数万人, absorb( idcode year) vce(cluster procode year)
 
 


 



		
 

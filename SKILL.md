---
name: nc-api-search
description: Search NC Cloud framework APIs, methods, and classes when developing Yonyou NC Cloud extensions. Triggers when the user asks about finding NC methods, searching NC Cloud APIs, locating framework classes, or exploring what NC Cloud provides for a specific task (e.g., "how do I do X in NC Cloud", "find a method that does Y", "what NC class handles Z"). Also trigger for keywords: NC Cloud, 用友, NC API, NC方法, NC类, NCHome, ruike_home, yonyou, scmpub, 单据转换, 订单, 到货单. NOT for general Java/Spring questions or non-NC framework APIs.
---

# NC Cloud API Search

Search the NC Cloud framework's massive class library (310K+ classes across 3200+ JARs) to find the right API for any development task.

## When to Use This Skill

Invoke this skill whenever the user:
- Asks "how do I do X in NC Cloud" or "what method does Y"
- Wants to find a class or method in the NC Cloud framework
- Is about to write code and needs to know if NC already provides a solution
- Mentions specific NC Cloud terms (bill type, transaction type, approval, save, write, etc.)

## How It Works

The project has a pre-built class index at `tools/nc-class-index.txt` (312K classes, 26 MB). This index maps every class name to its JAR file:

```
fully.qualified.ClassName<TAB>relative/path/to.jar
```

Search is instant (130ms via Select-String). Drill-down into method signatures uses `javap`.

## Workflow

### Step 1: Ensure the index exists

Check if `tools/nc-class-index.txt` exists in the project. If not:

```powershell
# 1. Read NC Home from .idea/NCHomeConfigSetting.xml
$nchome = Select-String -Path ".idea\NCHomeConfigSetting.xml" -Pattern 'homePath.*value="([^"]+)"' | ForEach-Object { $_.Matches.Groups[1].Value }
# 2. Build index (takes ~8 minutes)
.\tools\build-class-index.ps1 -HomePath $nchome
```

### Step 2: Search by keyword

Translate the user's intent into English keywords (NC Cloud's codebase is all English), then search:

```powershell
Select-String -Path "tools/nc-class-index.txt" -Pattern "<Keyword>" | Select-Object -First 30
```

**Search strategy — iterate through concepts:**
1. Start with the most specific keyword: e.g., "BillFlow", "AssistNum", "Transtype"
2. If few results, try broader: e.g., "Bill.*Convert", "Num.*Calculate"
3. Combine domain + action: e.g., "so.*Sender", "pu.*fill", "ic.*rewrite"
4. Try Chinese-to-English concept mapping:
   - 单据类型转化 → BillFlow, Transtype, Convert, BillRelation
   - 辅数量 → AssistNum, AstNum, SecondaryQty
   - 生单/推单 → GenBill, PushBill, GenerateBill
   - 回写 → Rewrite, WriteBack, CounterWrite
   - 审批 → Approve, Approval, Audit
   - 保存 → Save, Write, Maintain, Persist
   - 查询 → Query, Search, Find, Retrieve
   - 填充 → Fill, DefaultValue, AutoSet, ValueFill
   - 校验 → Check, Validate, Verify, Rule
   - 关闭 → Close, Shut, Terminate
   - 价格 → Price, Cost, Fee, Amount
   - 组织 → Org, Organization, Group, Corp
   - 物料 → Material, Item, Product
   - 仓库 → Stordoc, Warehouse, Storage
   - 客户/供应商 → Customer, Supplier, Cust, Sup

**Present results clearly:**
- Group by module when there are many matches
- Show fully qualified class name + JAR path
- For the most promising classes, drill into method signatures

### Step 3: Drill down into methods

For the most promising 3-5 classes, show their public method signatures:

```powershell
$ncHome = (Select-String -Path ".idea\NCHomeConfigSetting.xml" -Pattern 'homePath.*value="([^"]+)"').Matches.Groups[1].Value
& javap -public -classpath "$ncHome\<relative-jar-path>" <fully.qualified.ClassName>
```

**Important**: The class index stores JAR paths relative to NC Home. Prepend the NC Home path before running javap. If NC Home is `D:\ruike_home` and the index shows `modules\scmpub\lib\pubscmpub_api.jar`, the full path is `D:\ruike_home\modules\scmpub\lib\pubscmpub_api.jar`.

### Step 4: Present findings

Organize results into a table:

| Class | Purpose | Key Methods |
|-------|---------|-------------|
| `fully.qualified.Name` | What it does | `method1()`, `method2()` |

Always include:
- Which JAR the class is in
- Whether it's public API (`modules/*/lib/`) or private implementation (`modules/*/META-INF/lib/`)
- How it relates to the user's task

## Tips

- **NC Cloud naming conventions**: `nc.bs.<module>.*` = business logic, `nc.itf.<module>.*` = interfaces, `nc.vo.<module>.*` = value objects, `nc.impl.<module>.*` = implementations, `nccloud.web.<module>.*` = web UI
- **SCM modules**: `so`=sales, `pu`=purchasing, `ic`=inventory, `dm`=delivery, `ct`=contract, `qc`=quality, `scmpub`=SCM public
- **The IRule interface** (`nc.impl.pubapp.pattern.rule.IRule<T>`) is THE extension point for adding custom logic to NC Cloud operations
- **NCLocator** (`nc.bs.framework.common.NCLocator`) is the service locator for looking up any framework service
- If javap fails with "class not found", the class may have dependencies in other JARs — try adding the module's other JARs to the classpath

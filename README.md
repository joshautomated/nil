# Nil

**The trading robot that does nothing.** For MetaTrader 5.

![Nil asleep in his deck chair, breathing](nil.gif)

| His record | |
|---|---|
| Losing trades | 0 |
| Maximum drawdown | 0.00% |
| Spread paid | 0.00 |
| Margin calls | 0 |
| Trades | 0 |
| Result, any market, any year | 0.00 |

It sounds worse than it is. When Europe's market regulators looked at retail CFD accounts, [74 to 89 in 100 lost money](https://www.consob.it/documents/1912911/1970971/esma35_43_1000.pdf/6dc9bc30-c528-09dc-9430-398c8df4c3af). An account run by Nil finishes ahead of every one of them.

## What he does

Nothing. He sleeps on your chart and keeps score.

Every finished week in which you closed a trade is a match. You made money: your point. You lost money: his point, because he made exactly 0.00. Your last twelve trading weeks count from the moment he lies down, so you do not have to wait for the answer.

![Nil on a MetaTrader 5 chart: 0 to 0, no finished trading week yet](nil.jpg)

Press **Share** and he writes a picture with the score into `MQL5\Files\Nil`. It shows the weeks, never your money.

## The strategy

```mql5
void OnTick() { }
```

## Install

1. Download [`Nil.ex5`](Nil.ex5), or compile `Nil.mq5` yourself.
2. In MetaTrader 5: File, Open Data Folder, `MQL5`, `Experts`. Put him there.
3. Right-click Expert Advisors in the Navigator, press Refresh, and drag him onto a spare chart.

Algo Trading can stay off. He needs no DLL, sends nothing anywhere, and there is no order function in the code.

## Questions

**Does he work on gold?** He does nothing on gold too.

**Which timeframe?** Every one of them.

**How do I backtest him?** Strategy Tester, any symbol, any period. Take your time.

**Is he a martingale?** No.

**Can I copy his trades?** You are doing it right now.

**He is beating me.** That is not a question. But yes, most people. You can also play him for forty seconds, without any money: [joshautomated.com/nil](https://joshautomated.com/nil)

**Do you have one that trades?** [We do](https://joshautomated.com/bots/mt5). It says no to nearly everything it sees. You can test its brain free before you buy anything.

## Contributing

Pull requests that make him do something will be closed. He will not notice.

## Licence

The code is MIT. Nil himself, his name and his pictures belong to JOSH AUTOMATED; you may pass them on unchanged together with this project.

Trading carries a high risk of loss. Doing nothing does not. This is not financial advice, and he is not listening.
